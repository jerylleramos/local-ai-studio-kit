# Personal finance workspace

This folder holds my private money data. It stays on this computer. Edit the categories and account names below to fit you.

## Hard rules
- **Never do arithmetic in your head.** Every total, average, sum, percent or comparison comes from a Python script (`py`, pandas). Save the script in `scripts\` and show its output. If you cannot run it, say so; never estimate.
- Never send any of this data online, and never copy it outside this folder. No Google, Metricool or web tools here.
- Never write a statement password to a file, a script, a log or the ledger. If a PDF is password-protected, ask the user for it and pass it in memory only (`pdfplumber.open(path, password=pw)` with `pw = getpass.getpass()`).
- Never edit or delete files in `statements\`. They are the source of truth.
- Keep personal money and business money apart: business rows get `account` = `business` and are left out of personal totals unless asked.

## Files
- `statements\`: bank, e-wallet and credit card exports (CSV, XLSX, PDF) and bills dropped in by the user.
- `ledger.csv`: one row per transaction. Columns: `date` (YYYY-MM-DD), `description`, `amount_php` (money out is negative, money in is positive), `category`, `account` (e.g. bdo, bpi, gcash, maya, cash, business), `source_file`, `note`.
- `assets.csv`: balance snapshots. Columns: `date`, `account`, `type` (cash, savings, e-wallet, investment, debt), `balance_php` (debt is negative), `note`. Add a row when the user gives a balance; never invent one.
- `scripts\`: the Python you write. `reports\`: summaries named `YYYY-MM-monthly.md`.

## Categories
Income, Bills: Electricity (Meralco), Bills: Water, Bills: Internet, Bills: Phone, Rent / Housing, Loans & Credit card, Groceries, Food & Dining, Transport & Fuel, Shopping, Health, Subscriptions, Family & Gifts, Savings & Investments, Transfers (between own accounts, left out of spending), Other.
Hints: supermarkets (Puregold, SM Supermarket/Savemore, Robinsons, Walter Mart) are Groceries, not Shopping. Money received from another person is Income (or ask), not Transfers; Transfers is only between the user's own accounts (e.g. Cash In from my BPI).
If a row is unclear, put it in Other with a note and list it for the user; do not guess.

## Importing a statement
1. Read the file with a script (pandas for CSV/XLSX, pdfplumber for PDF). Scanned image PDFs have no text: say so.
2. Show the first rows you parsed and the count, so the user can confirm the columns.
3. Skip rows already in `ledger.csv` (same date, amount, description, account).
4. Append, then print: rows added, total in, total out, and the date range.

## Monthly report
Lead with one plain sentence (where the money went, what changed). Then a table by category: this month, last month, change. Then bills due or missed, the 5 biggest expenses, and net worth from the latest `assets.csv` rows. End with one or two suggestions. Amounts as ₱1,234.56 everywhere, including script output (never $).
