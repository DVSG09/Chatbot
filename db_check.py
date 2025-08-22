import sqlite3

conn = sqlite3.connect('sarathi_feed.db')
cursor = conn.cursor()

# Show document info from feed_entries
print("Documents in feed_entries:")
cursor.execute("PRAGMA table_info(feed_entries);")
columns = [col[1] for col in cursor.fetchall()]
print("Columns:", columns)

# Try to show id, filename, and content if available
try:
    cursor.execute("SELECT id, filename, content FROM feed_entries LIMIT 10;")
except sqlite3.OperationalError:
    cursor.execute("SELECT * FROM feed_entries LIMIT 10;")
print(cursor.fetchall())

conn.close()