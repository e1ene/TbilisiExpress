import random
from datetime import datetime, timedelta
import pyodbc
from faker import Faker

fake = Faker()
Faker.seed(42)
random.seed(42)

# 1. UPDATE SERVER NAME IF NEEDED (e.g., r"localhost\SQLEXPRESS" or "localhost")
SERVER = r"localhost"
DATABASE = "TbilisiExpressDB"

# Auto-detect installed SQL Server ODBC driver (17 or 18)
drivers = [d for d in pyodbc.drivers() if "SQL Server" in d]
driver = drivers[-1] if drivers else "ODBC Driver 17 for SQL Server"

conn_str = (
    f"DRIVER={{{driver}}};"
    f"SERVER={SERVER};"
    f"DATABASE={DATABASE};"
    f"Trusted_Connection=yes;"
    f"TrustServerCertificate=yes;"
)

conn = pyodbc.connect(conn_str)
cursor = conn.cursor()
cursor.fast_executemany = True

districts = ["Vake", "Saburtalo", "Vera", "Gldani", "Isani", "Didube", "Mtatsminda", "Chugureti"]
categories = ["Georgian Cuisine", "Fast Food", "Supermarket", "Pharmacy", "Bakery"]
vehicles = ["Bike", "Scooter", "Car"]

menu_templates = {
    "Georgian Cuisine": [("Khinkali (10 pcs)", 18.00), ("Imeruli Khachapuri", 22.50), ("Adjaruli Khachapuri", 24.00), ("Lobiani", 14.00), ("Mtsvadi Pork", 28.00), ("Ojakhuri", 21.00), ("Tarragon Lemonade", 4.50)],
    "Fast Food": [("Double Cheeseburger", 19.50), ("Chicken Shawarma", 13.00), ("Pepperoni Pizza", 29.00), ("French Fries", 7.50), ("Crispy Wings (8 pcs)", 17.00), ("Cola 0.5L", 3.50)],
    "Supermarket": [("Milk 2.2% 1L", 5.20), ("Eggs (10 pcs)", 6.80), ("Sourdough Bread", 3.40), ("Banana 1kg", 4.90), ("Imeruli Cheese 500g", 11.50), ("Mineral Water 1.5L", 2.10)],
    "Pharmacy": [("Vitamin D3", 24.00), ("Ibuprofen 400mg", 8.50), ("Hydrating Hand Cream", 15.00), ("Herbal Throat Lozenges", 11.00), ("SPF 50 Sunscreen", 48.00)],
    "Bakery": [("Croissant", 5.50), ("Cinnamon Roll", 7.00), ("Chocolate Eclair", 6.50), ("Americano", 6.00), ("Cappuccino", 7.50)]
}

print("1/6 Inserting Customers...")
base_date = datetime(2025, 1, 1)
customers = []
for i in range(2000):
    created = base_date + timedelta(days=random.randint(0, 680), hours=random.randint(0, 23))
    customers.append((
        fake.name(),
        f"user{i}_{fake.user_name()}@example.com",
        f"+995 5{random.randint(10, 99)} {random.randint(100000, 999999)}",
        random.choice(districts),
        created
    ))
cursor.executemany(
    "INSERT INTO Customers (FullName, Email, Phone, District, CreatedAt) VALUES (?, ?, ?, ?, ?)",
    customers
)
conn.commit()

print("2/6 Inserting Merchants...")
merchants = []
for i in range(80):
    cat = random.choice(categories)
    merchants.append((
        f"{fake.company()} - {cat.split()[0]} #{i+1}",
        cat,
        random.choice(districts),
        round(random.uniform(3.40, 4.98), 2),
        1 if random.random() > 0.05 else 0
    ))
cursor.executemany(
    "INSERT INTO Merchants (MerchantName, Category, District, Rating, IsActive) VALUES (?, ?, ?, ?, ?)",
    merchants
)
conn.commit()

print("3/6 Inserting Products...")
cursor.execute("SELECT MerchantID, Category FROM Merchants")
merchant_rows = cursor.fetchall()
products = []
for m_id, cat in merchant_rows:
    for item_name, base_price in menu_templates[cat]:
        varied_price = round(base_price * random.uniform(0.9, 1.15), 2)
        products.append((m_id, item_name, varied_price, random.randint(20, 500)))
cursor.executemany(
    "INSERT INTO Products (MerchantID, ProductName, PriceGEL, StockQuantity) VALUES (?, ?, ?, ?)",
    products
)
conn.commit()

print("4/6 Inserting Couriers...")
couriers = []
for _ in range(150):
    couriers.append((
        fake.name(),
        random.choices(vehicles, weights=[0.45, 0.35, 0.20])[0],
        (base_date + timedelta(days=random.randint(0, 650))).date()
    ))
cursor.executemany(
    "INSERT INTO Couriers (FullName, VehicleType, JoinedDate) VALUES (?, ?, ?)",
    couriers
)
conn.commit()

print("5/6 Generating 35,000 Orders...")
cursor.execute("SELECT ProductID, MerchantID, PriceGEL FROM Products")
all_products = cursor.fetchall()
products_by_merchant = {}
for p_id, m_id, price in all_products:
    products_by_merchant.setdefault(m_id, []).append((p_id, float(price)))

merchant_ids = list(products_by_merchant.keys())
orders = []
statuses = ["Delivered", "Cancelled", "Preparing", "Pending"]
status_weights = [0.86, 0.10, 0.02, 0.02]

for _ in range(35000):
    c_id = random.randint(1, 2000)
    m_id = random.choice(merchant_ids)
    status = random.choices(statuses, weights=status_weights)[0]
    order_ts = base_date + timedelta(
        days=random.randint(0, 700),
        hours=random.choices(range(24), weights=[1,1,1,1,1,1,2,3,4,5,6,8,10,9,7,6,7,9,11,12,10,7,4,2])[0],
        minutes=random.randint(0, 59)
    )
    if status == "Delivered":
        courier_id = random.randint(1, 150)
        delivered_ts = order_ts + timedelta(minutes=random.randint(18, 65))
    elif status == "Preparing":
        courier_id = random.randint(1, 150)
        delivered_ts = None
    else:
        courier_id = None
        delivered_ts = None

    fee = random.choice([0.00, 2.50, 3.50, 4.50, 5.90])
    orders.append((c_id, m_id, courier_id, status, order_ts, delivered_ts, fee))

cursor.executemany(
    """INSERT INTO Orders (CustomerID, MerchantID, CourierID, OrderStatus, OrderTimestamp, DeliveredTimestamp, DeliveryFeeGEL)
       VALUES (?, ?, ?, ?, ?, ?, ?)""",
    orders
)
conn.commit()

print("6/6 Generating OrderItems (~70,000 rows)...")
cursor.execute("SELECT OrderID, MerchantID FROM Orders")
order_rows = cursor.fetchall()
order_items = []
for o_id, m_id in order_rows:
    m_products = products_by_merchant[m_id]
    chosen = random.sample(m_products, k=random.randint(1, min(4, len(m_products))))
    for p_id, price in chosen:
        order_items.append((o_id, p_id, random.randint(1, 3), price))

# Insert in chunks of 10,000 for smooth memory usage
for i in range(0, len(order_items), 10000):
    cursor.executemany(
        "INSERT INTO OrderItems (OrderID, ProductID, Quantity, UnitPriceGEL) VALUES (?, ?, ?, ?)",
        order_items[i:i+10000]
    )
    conn.commit()

print("Done! Database seeded successfully.")
cursor.close()
conn.close()