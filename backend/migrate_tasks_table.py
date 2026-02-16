"""Migration script to add missing columns to tasks table"""
import asyncio
import asyncpg
import os
from dotenv import load_dotenv

load_dotenv()

async def migrate():
    """Add missing columns to tasks table"""
    database_url = os.getenv("DATABASE_URL")
    if not database_url:
        print("ERROR: DATABASE_URL not found in environment")
        return

    # Convert asyncpg URL format
    database_url = database_url.replace("postgresql+asyncpg://", "postgresql://")

    conn = await asyncpg.connect(database_url)

    try:
        # Add missing columns if they don't exist
        columns_to_add = [
            ("due_date", "TIMESTAMP"),
            ("tags", "VARCHAR"),
            ("recurrence_pattern", "VARCHAR"),
            ("reminder_time", "VARCHAR"),
            ("next_occurrence", "TIMESTAMP"),
            ("reminder_sent", "BOOLEAN DEFAULT FALSE"),
        ]

        for column_name, column_type in columns_to_add:
            try:
                await conn.execute(f"""
                    ALTER TABLE tasks
                    ADD COLUMN IF NOT EXISTS {column_name} {column_type}
                """)
                print(f"[OK] Added column: {column_name}")
            except Exception as e:
                print(f"[ERROR] Error adding {column_name}: {e}")

        print("\n[OK] Migration completed successfully!")

    finally:
        await conn.close()

if __name__ == "__main__":
    asyncio.run(migrate())
