import streamlit as st
import mysql.connector
import pandas as pd
from mysql.connector import Error

# --- 1. DATABASE CONFIGURATION ---
# ⚠️ IMPORTANT: Update these with your MySQL credentials!
DB_CONFIG = {
    'host': 'localhost',
    'user': 'root',  # Or 'admin_user' if you want to test privileges
    'password': 'google sumukh', # 👈 EDIT THIS
    'database': 'e_commerce_db'
}

# --- 2. HELPER FUNCTION TO CONNECT TO DB ---
def get_db_connection():
    """Establishes a connection to the MySQL database."""
    try:
        conn = mysql.connector.connect(**DB_CONFIG)
        return conn
    except Error as e:
        st.error(f"Error connecting to MySQL: {e}")
        return None

def fetch_query(query, params=None):
    """Fetches data from the database using a given query."""
    conn = get_db_connection()
    if conn:
        try:
            cursor = conn.cursor(dictionary=True)
            if params:
                cursor.execute(query, params)
            else:
                cursor.execute(query)
            
            # For SELECT, fetchall. For others, commit.
            if query.strip().upper().startswith("SELECT"):
                result = cursor.fetchall()
                return result
            else:
                conn.commit()
                return None
        except Error as e:
            st.error(f"Error executing query: {e}")
            return None
        finally:
            if 'cursor' in locals():
                cursor.close()
            conn.close()
    return None

def call_procedure(proc_name, args=()):
    """Calls a stored procedure and commits the transaction."""
    conn = get_db_connection()
    if conn:
        try:
            cursor = conn.cursor()
            cursor.callproc(proc_name, args)
            conn.commit()
            st.success(f"Procedure '{proc_name}' executed successfully!")
        except Error as e:
            st.error(f"Error calling procedure '{proc_name}': {e}")
        finally:
            cursor.close()
            conn.close()

# --- 3. HELPER FUNCTION ---
def get_all_products():
    """Helper to fetch all products for select boxes.
    Hides stock count from the display text.
    """
    products = fetch_query("SELECT Product_id, ProductName, Stock FROM Product ORDER BY ProductName")
    if products:
        # The key (display text) no longer has stock.
        # The value (tuple) still has stock for internal use.
        return {f"{p['Product_id']} - {p['ProductName']}": (p['Product_id'], p['Stock']) for p in products}
    return {}

# --- 4. STREAMLIT APP LAYOUT ---

st.set_page_config(page_title="DBMS Mini-Project Demo", layout="wide")
st.title("📦 E-Commerce Database Demo")
st.write("UE23CS351A - Database Management System")

# --- 5. SIDEBAR NAVIGATION ---
st.sidebar.title("Navigation")
page = st.sidebar.radio(
    "Go to", 
    (
        "🔧 CRUD Operations (Products)", 
        "🔍 Complex Queries", 
        "⚙️ Functions",
        "⚙️ Procedures",
        "🚀 Trigger Demonstration"
    )
)

# --- 6. PAGE: CRUD OPERATIONS ---
if page == "🔧 CRUD Operations (Products)":
    st.header("CRUD on `Product` Table")
    st.markdown("This demonstrates the **Create, Read, Update, and Delete** operations.")
    
    crud_option = st.selectbox("Choose Operation:", ["Create (Insert)", "Read (Select)", "Update", "Delete"])

    if crud_option == "Create (Insert)":
        st.subheader("Create a New Product")
        with st.form("create_form"):
            name = st.text_input("Product Name")
            mrp = st.number_input("MRP", min_value=0.01, step=0.01)
            stock = st.number_input("Stock", min_value=0, step=1)
            submitted = st.form_submit_button("Add Product")
            
            if submitted:
                if not name or mrp <= 0 or stock < 0:
                    st.warning("Please fill in all fields correctly.")
                else:
                    query = "INSERT INTO Product (ProductName, MRP, Stock) VALUES (%s, %s, %s)"
                    fetch_query(query, (name, mrp, stock))
                    st.success(f"Product '{name}' added successfully!")
                    st.balloons()

    elif crud_option == "Read (Select)":
        st.subheader("Read All Products")
        if st.button("Show All Products"):
            products = fetch_query("SELECT Product_id, ProductName, MRP, Stock FROM Product")
            if products:
                st.dataframe(pd.DataFrame(products), use_container_width=True)
            else:
                st.info("No products found.")

    elif crud_option == "Update":
        st.subheader("Update an Existing Product")
        product_map_raw = get_all_products()
        # Create a simple {display_name: product_id} map
        product_map = {name: id_stock[0] for name, id_stock in product_map_raw.items()}

        if not product_map:
            st.warning("No products available to update.")
        else:
            selected_product_str = st.selectbox("Select Product to Update:", product_map.keys())
            product_id = product_map[selected_product_str]
            
            # Get current details
            current_product = fetch_query("SELECT ProductName, MRP, Stock FROM Product WHERE Product_id = %s", (product_id,))
            
            if current_product:
                with st.form("update_form"):
                    new_name = st.text_input("Product Name", value=current_product[0]['ProductName'])
                    new_mrp = st.number_input("MRP", min_value=0.01, step=0.01, value=float(current_product[0]['MRP']))
                    new_stock = st.number_input("Stock", min_value=0, step=1, value=current_product[0]['Stock'])
                    update_submitted = st.form_submit_button("Update Product")
                    
                    if update_submitted:
                        query = "UPDATE Product SET ProductName = %s, MRP = %s, Stock = %s WHERE Product_id = %s"
                        fetch_query(query, (new_name, new_mrp, new_stock, product_id))
                        st.success(f"Product ID {product_id} updated successfully!")

    elif crud_option == "Delete":
        st.subheader("Delete a Product")
        product_map_raw = get_all_products()
        product_map = {name: id_stock[0] for name, id_stock in product_map_raw.items()}

        if not product_map:
            st.warning("No products available to delete.")
        else:
            selected_product_str = st.selectbox("Select Product to Delete:", product_map.keys())
            product_id = product_map[selected_product_str]
            
            st.warning(f"**Warning:** You are about to delete '{selected_product_str}'. This action cannot be undone.")
            if st.button("Confirm Delete", type="primary"):
                try:
                    fetch_query("DELETE FROM Product WHERE Product_id = %s", (product_id,))
                    st.success(f"Product ID {product_id} deleted successfully!")
                except Exception as e:
                    st.error(f"Could not delete product. It might be referenced in an order. Error: {e}")

# --- 7. PAGE: COMPLEX QUERIES ---
elif page == "🔍 Complex Queries":
    st.header("Demonstration of Complex Queries")
    
    st.subheader("1. Aggregate Query")
    st.markdown("**Purpose:** Get the total sales revenue and total units sold for each product.")
    if st.button("Run Aggregate Query"):
        query = """
            SELECT
                p.ProductName,
                SUM(oi.Quantity * oi.PriceAtPurchase) AS TotalRevenue,
                SUM(oi.Quantity) AS TotalUnitsSold
            FROM OrderItem oi
            JOIN Product p ON oi.Product_id = p.Product_id
            GROUP BY p.ProductName
            ORDER BY TotalRevenue DESC;
        """
        result = fetch_query(query)
        if result:
            st.dataframe(pd.DataFrame(result), use_container_width=True)

    st.subheader("2. Join Query (Multiple Tables)")
    st.markdown("**Purpose:** Find all reviews (rating > 3), showing the customer's name and the product's name.")
    if st.button("Run Join Query"):
        query = """
            SELECT
                CONCAT(c.f_name, ' ', c.l_name) AS CustomerName,
                p.ProductName,
                r.Rating,
                r.Description
            FROM Review r
            JOIN Customer c ON r.Customer_id = c.Customer_id
            JOIN Product p ON r.Product_id = p.Product_id
            WHERE r.Rating > 3;
        """
        result = fetch_query(query)
        if result:
            st.dataframe(pd.DataFrame(result), use_container_width=True)
            
    st.subheader("3. Nested Query (Subquery in WHERE)")
    st.markdown("**Purpose:** Find all customers who have *not* placed any orders yet.")
    if st.button("Run Nested Query"):
        query = """
            SELECT
                Customer_id,
                f_name,
                l_name,
                Email
            FROM Customer
            WHERE Customer_id NOT IN (
                SELECT DISTINCT Customer_id
                FROM `Order`
                WHERE Customer_id IS NOT NULL
            );
        """
        result = fetch_query(query)
        if result:
            st.dataframe(pd.DataFrame(result), use_container_width=True)
        else:
            st.info("All customers have placed orders.")

# --- 8. PAGE: FUNCTIONS ---
elif page == "⚙️ Functions":
    st.header("Demonstration of Stored Functions")

    st.subheader("1. Function: `GetOrderTotal`")
    st.markdown("**Purpose:** Get the total for a specific order by calling the `GetOrderTotal(order_id)` function.")
    
    order_ids = fetch_query("SELECT Order_id FROM `Order`")
    if order_ids:
        selected_order_id = st.selectbox(
            "Select an Order ID to total:",
            [o['Order_id'] for o in order_ids]
        )
        
        if st.button("Calculate Order Total"):
            query = "SELECT GetOrderTotal(%s) AS CalculatedTotal"
            result = fetch_query(query, (selected_order_id,))
            if result:
                total = result[0]['CalculatedTotal']
                st.metric(label=f"Total for Order #{selected_order_id}", value=f"₹{total:,.2f}")
    else:
        st.info("No orders in the database to total.")

    st.subheader("2. Function: `GetProductStockStatus`")
    st.markdown("This function checks the stock of a product and returns its status.")
    
    product_map_raw = get_all_products()
    product_map = {name: id_stock[0] for name, id_stock in product_map_raw.items()}

    if not product_map:
        st.warning("No products available.")
    else:
        selected_product_str = st.selectbox("Select Product to Check Status:", product_map.keys())
        product_id = product_map[selected_product_str]
        
        if st.button("Check Stock Status"):
            query = "SELECT GetProductStockStatus(%s) AS Status"
            result = fetch_query(query, (product_id,))
            if result:
                status = result[0]['Status']
                st.metric(label="Stock Status", value=status)
                if status == "Low Stock":
                    st.warning("Stock is low!")
                elif status == "Out of Stock":
                    st.error("Product is out of stock!")
                else:
                    st.success("Product is in stock.")

# --- 9. PAGE: PROCEDURES ---
elif page == "⚙️ Procedures":
    st.header("Demonstration of Stored Procedures")

    st.subheader("1. Procedure: `AddToCart`")
    st.markdown("This procedure adds an item to a cart, or updates its quantity if it already exists.")
    
    with st.form("procedure_form"):
        # Get available Cart IDs
        cart_ids = fetch_query("SELECT Cart_id FROM Cart")
        if cart_ids:
            cart_id = st.selectbox(
                "Select a Cart ID:",
                [c['Cart_id'] for c in cart_ids]
            )
        else:
            st.error("No carts found. Please add carts to the database.")
            st.stop()
        
        # Helper to select product
        proc_prod_map_raw = get_all_products()
        proc_prod_map = {name: id_stock[0] for name, id_stock in proc_prod_map_raw.items()}
        proc_prod_str = st.selectbox("Select Product to Add:", proc_prod_map.keys())
        proc_prod_id = proc_prod_map[proc_prod_str]
        
        quantity = st.number_input("Quantity", min_value=1, step=1, value=1)
        
        proc_submitted = st.form_submit_button("Call AddToCart Procedure")
        
        if proc_submitted:
            call_procedure("AddToCart", (cart_id, proc_prod_id, quantity))
            
            st.write(f"Verifying new contents for Cart #{cart_id}:")
            cart_items = fetch_query(
                "SELECT p.ProductName, ci.Quantity FROM CartItem ci JOIN Product p ON ci.Product_id = p.Product_id WHERE ci.Cart_id = %s",
                (cart_id,)
            )
            if cart_items:
                st.dataframe(pd.DataFrame(cart_items))

# --- 10. PAGE: TRIGGER DEMONSTRATION (MODIFIED) ---
elif page == "🚀 Trigger Demonstration":
    st.header("Demonstration of `AfterInsert` & `AfterDelete` Triggers")
    st.markdown("""
    This page proves your triggers work. We will manually INSERT and DELETE from `OrderItem`
    using **Order_id = 1** (which exists in your sample data) and watch the `Product` stock change.
    """)

    product_map_raw = get_all_products()
    if not product_map_raw:
        st.warning("No products in the database to test.")
    else:
        # Create a map {display_name: (product_id, stock)}
        product_options = {name: id_stock for name, id_stock in product_map_raw.items()}
        selected_product_str = st.selectbox(
            "Select a Product to Test:",
            product_options.keys()
        )
        
        product_id, initial_stock = product_options[selected_product_str]
        
        # --- NEW LOGIC for Before/After ---
        # Initialize session state when product changes
        if 'product_id' not in st.session_state or st.session_state.product_id != product_id:
            st.session_state.product_id = product_id
            st.session_state.stock_before = initial_stock
            st.session_state.stock_after = initial_stock

        st.subheader(f"Test Zone: {selected_product_str}")
        
        col1, col2 = st.columns(2)
        with col1:
            # Show the "Before" value from session state
            st.metric(label="Stock Before Action", value=st.session_state.stock_before)

            # --- Trigger 1: AfterInsert (SALE) ---
            if st.button("add item", type="primary"):
                # 1. Get current stock and store as "before"
                before_stock_result = fetch_query("SELECT Stock FROM Product WHERE Product_id = %s", (product_id,))
                st.session_state.stock_before = before_stock_result[0]['Stock']
                
                # 2. Run the INSERT
                insert_query = "INSERT INTO OrderItem (Order_id, Product_id, Quantity, PriceAtPurchase) VALUES (%s, %s, %s, %s)"
                fetch_query(insert_query, (1, product_id, 1, 10.00))
                
                # 3. Get new stock and store as "after"
                after_stock_result = fetch_query("SELECT Stock FROM Product WHERE Product_id = %s", (product_id,))
                st.session_state.stock_after = after_stock_result[0]['Stock']
                
                st.success("`AfterInsert_OrderItem` ran!")
                st.rerun()

        with col2:
            # Show the "After" value from session state
            st.metric(label="Stock After Action", value=st.session_state.stock_after)

            # --- Trigger 2: AfterDelete (RETURN) ---
            if st.button("remove item"):
                # 1. Get current stock and store as "before"
                before_stock_result = fetch_query("SELECT Stock FROM Product WHERE Product_id = %s", (product_id,))
                st.session_state.stock_before = before_stock_result[0]['Stock']

                # 2. Run the DELETE
                delete_query = "DELETE FROM OrderItem WHERE Order_id = %s AND Product_id = %s LIMIT 1"
                fetch_query(delete_query, (1, product_id))
                
                # 3. Get new stock and store as "after"
                after_stock_result = fetch_query("SELECT Stock FROM Product WHERE Product_id = %s", (product_id,))
                st.session_state.stock_after = after_stock_result[0]['Stock']
                
                st.info("`AfterDelete_OrderItem` ran!")
                st.rerun()