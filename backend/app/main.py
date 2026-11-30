
import os
from pathlib import Path
from datetime import datetime, time, timedelta
from zoneinfo import ZoneInfo
from contextlib import closing

import psycopg2
from psycopg2.extras import RealDictCursor
from dotenv import load_dotenv
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field


# --------------------------------------------------
# ENVIRONMENT CONFIGURATION
# --------------------------------------------------

load_dotenv(Path(__file__).resolve().parents[1] / ".env")

DATABASE_URL = os.getenv("DATABASE_URL")
SHOP_ID = os.getenv("SHOP_ID")


# --------------------------------------------------
# FASTAPI APPLICATION
# --------------------------------------------------

app = FastAPI(
    title="KadaiKural API",
    description="The Voice of Every Shop",
    version="1.2.0",
)


# --------------------------------------------------
# DATABASE CONNECTION
# --------------------------------------------------

def get_connection():
    if not DATABASE_URL:
        raise HTTPException(
            500,
            "DATABASE_URL is missing in backend/.env"
        )

    if not SHOP_ID:
        raise HTTPException(
            500,
            "SHOP_ID is missing in backend/.env"
        )

    try:
        return psycopg2.connect(
            DATABASE_URL,
            sslmode="require",
            cursor_factory=RealDictCursor,
        )

    except Exception as exc:
        print("Database connection error:", exc)

        raise HTTPException(
            503,
            "Could not connect to the database"
        )


# --------------------------------------------------
# PYDANTIC MODELS
# --------------------------------------------------

class ProductCreate(BaseModel):
    name: str = Field(min_length=1, max_length=150)
    price: float = Field(ge=0)
    stock: int = Field(ge=0)
    low_stock_at: int = Field(default=5, ge=0)


class ProductUpdate(BaseModel):
    name: str = Field(min_length=1, max_length=150)
    price: float = Field(ge=0)
    stock: int = Field(ge=0)
    low_stock_at: int = Field(default=5, ge=0)


class StockUpdate(BaseModel):
    quantity: int = Field(ge=0)


class SaleItem(BaseModel):
    product_id: str
    quantity: int = Field(gt=0)


class SaleCreate(BaseModel):
    items: list[SaleItem] = Field(min_length=1)


# --------------------------------------------------
# HOME
# --------------------------------------------------

@app.get("/")
def home():
    return {
        "message": "Welcome to KadaiKural API"
    }


# --------------------------------------------------
# HEALTH CHECK
# --------------------------------------------------

@app.get("/health")
def health():
    try:
        with closing(get_connection()) as conn:
            with conn.cursor() as cur:
                cur.execute("SELECT 1")
                cur.fetchone()

        return {
            "status": "healthy",
            "database": "connected"
        }

    except HTTPException:
        raise

    except Exception as exc:
        print("Health check error:", exc)

        raise HTTPException(
            503,
            "Database health check failed"
        )


# --------------------------------------------------
# GET ALL PRODUCTS
# --------------------------------------------------

@app.get("/api/products")
def get_products():
    with closing(get_connection()) as conn:
        with conn.cursor() as cur:
            cur.execute(
                """
                SELECT
                    id,
                    name,
                    price,
                    stock,
                    low_stock_at,
                    created_at
                FROM products
                WHERE shop_id = %s
                ORDER BY created_at DESC
                """,
                (SHOP_ID,),
            )

            return cur.fetchall()


# --------------------------------------------------
# CREATE PRODUCT
# --------------------------------------------------

@app.post("/api/products")
def create_product(product: ProductCreate):
    with closing(get_connection()) as conn:
        with conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    INSERT INTO products
                        (
                            shop_id,
                            name,
                            price,
                            stock,
                            low_stock_at
                        )
                    VALUES (%s, %s, %s, %s, %s)

                    RETURNING
                        id,
                        name,
                        price,
                        stock,
                        low_stock_at,
                        created_at
                    """,
                    (
                        SHOP_ID,
                        product.name.strip(),
                        product.price,
                        product.stock,
                        product.low_stock_at,
                    ),
                )

                return cur.fetchone()


# --------------------------------------------------
# UPDATE PRODUCT
# --------------------------------------------------

@app.put("/api/products/{product_id}")
def update_product(
    product_id: str,
    product: ProductUpdate
):
    cleaned_name = product.name.strip()

    if not cleaned_name:
        raise HTTPException(
            400,
            "Product name cannot be empty"
        )

    with closing(get_connection()) as conn:
        with conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    UPDATE products
                    SET
                        name = %s,
                        price = %s,
                        stock = %s,
                        low_stock_at = %s

                    WHERE id = %s
                      AND shop_id = %s

                    RETURNING
                        id,
                        name,
                        price,
                        stock,
                        low_stock_at,
                        created_at
                    """,
                    (
                        cleaned_name,
                        product.price,
                        product.stock,
                        product.low_stock_at,
                        product_id,
                        SHOP_ID,
                    ),
                )

                updated_product = cur.fetchone()

                if not updated_product:
                    raise HTTPException(
                        404,
                        "Product not found"
                    )

                return updated_product


# --------------------------------------------------
# UPDATE STOCK
# --------------------------------------------------

@app.patch("/api/products/{product_id}/stock")
def update_stock(
    product_id: str,
    update: StockUpdate
):
    with closing(get_connection()) as conn:
        with conn:
            with conn.cursor() as cur:
                cur.execute(
                    """
                    UPDATE products
                    SET stock = %s

                    WHERE id = %s
                      AND shop_id = %s

                    RETURNING
                        id,
                        name,
                        price,
                        stock,
                        low_stock_at
                    """,
                    (
                        update.quantity,
                        product_id,
                        SHOP_ID,
                    ),
                )

                product = cur.fetchone()

                if not product:
                    raise HTTPException(
                        404,
                        "Product not found"
                    )

                return product


# --------------------------------------------------
# CREATE SALE
# --------------------------------------------------

@app.post("/api/sales")
def create_sale(sale: SaleCreate):
    with closing(get_connection()) as conn:
        with conn:
            with conn.cursor() as cur:

                total = 0
                sale_lines = []

                # Validate products and stock.
                for item in sale.items:

                    cur.execute(
                        """
                        SELECT
                            id,
                            name,
                            price,
                            stock

                        FROM products

                        WHERE id = %s
                          AND shop_id = %s

                        FOR UPDATE
                        """,
                        (
                            item.product_id,
                            SHOP_ID,
                        ),
                    )

                    product = cur.fetchone()

                    if not product:
                        raise HTTPException(
                            404,
                            "Product not found"
                        )

                    if product["stock"] < item.quantity:
                        raise HTTPException(
                            400,
                            f"Not enough stock for {product['name']}"
                        )

                    unit_price = product["price"]

                    subtotal = unit_price * item.quantity

                    total += subtotal

                    sale_lines.append(
                        (
                            product,
                            item.quantity,
                            unit_price,
                            subtotal
                        )
                    )

                # Create sale record.
                cur.execute(
                    """
                    INSERT INTO sales
                        (shop_id, total_amount)

                    VALUES (%s, %s)

                    RETURNING
                        id,
                        total_amount,
                        created_at
                    """,
                    (
                        SHOP_ID,
                        total,
                    ),
                )

                sale_record = cur.fetchone()

                # Create sale items and reduce stock.
                for (
                    product,
                    quantity,
                    unit_price,
                    subtotal
                ) in sale_lines:

                    cur.execute(
                        """
                        INSERT INTO sale_items
                            (
                                sale_id,
                                product_id,
                                quantity,
                                unit_price,
                                subtotal
                            )

                        VALUES (%s, %s, %s, %s, %s)
                        """,
                        (
                            sale_record["id"],
                            product["id"],
                            quantity,
                            unit_price,
                            subtotal,
                        ),
                    )

                    cur.execute(
                        """
                        UPDATE products

                        SET stock = stock - %s

                        WHERE id = %s
                          AND shop_id = %s
                        """,
                        (
                            quantity,
                            product["id"],
                            SHOP_ID,
                        ),
                    )

                return {
                    "message": "Sale recorded successfully",
                    "sale": sale_record,
                }


# --------------------------------------------------
# SALES HISTORY
# --------------------------------------------------

@app.get("/api/sales")
def get_sales():
    with closing(get_connection()) as conn:
        with conn.cursor() as cur:

            cur.execute(
                """
                SELECT
                    s.id,
                    s.total_amount,
                    s.created_at,

                    COALESCE(
                        json_agg(
                            json_build_object(
                                'product_id', si.product_id,
                                'product_name', p.name,
                                'quantity', si.quantity,
                                'unit_price', si.unit_price,
                                'subtotal', si.subtotal
                            )
                            ORDER BY si.id
                        ) FILTER (WHERE si.id IS NOT NULL),

                        '[]'::json
                    ) AS items

                FROM sales s

                LEFT JOIN sale_items si
                    ON si.sale_id = s.id

                LEFT JOIN products p
                    ON p.id = si.product_id

                WHERE s.shop_id = %s

                GROUP BY s.id

                ORDER BY s.created_at DESC

                LIMIT 100
                """,
                (SHOP_ID,),
            )

            return cur.fetchall()


# --------------------------------------------------
# TODAY'S SALES REPORT
# --------------------------------------------------

@app.get("/api/reports/today")
def today_report():

    india = ZoneInfo("Asia/Kolkata")

    now = datetime.now(india)

    start = datetime.combine(
        now.date(),
        time.min,
        tzinfo=india
    )

    end = start + timedelta(days=1)

    with closing(get_connection()) as conn:
        with conn.cursor() as cur:

            cur.execute(
                """
                SELECT

                    COALESCE(
                        SUM(total_amount),
                        0
                    ) AS total_sales,

                    COUNT(*) AS transaction_count

                FROM sales

                WHERE shop_id = %s

                  AND created_at >= %s

                  AND created_at < %s
                """,
                (
                    SHOP_ID,
                    start,
                    end,
                ),
            )

            return cur.fetchone()
