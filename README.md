# Sales tax receipts

Reads a shopping basket on standard input and prints the receipt, with sales tax and import duty.

## Quick start

Requires Ruby 3.3 or later (built and tested on Ruby 4.0.10). The program uses only the standard library.

```sh
# Run with a basket file
ruby sales_tax.rb < samples/basket3.txt

# Run all three sample baskets from the brief
for f in samples/*.txt; do ruby sales_tax.rb < "$f"; echo; done

# Run with typed input (end with Ctrl-D)
ruby sales_tax.rb

# Run the tests
bundle install
bundle exec rake test        # all tests
bundle exec rake acceptance  # whole program: basket in, receipt out
bundle exec rake unit        # one function at a time
```

A basket file has one purchase per line. This is [samples/basket3.txt](samples/basket3.txt):

```text
1 imported bottle of perfume at 27.99
1 bottle of perfume at 18.99
1 packet of headache pills at 9.75
3 imported boxes of chocolates at 11.25
```

Output:

```text
1 imported bottle of perfume: 32.19
1 bottle of perfume: 20.89
1 packet of headache pills: 9.75
3 imported boxes of chocolates: 35.55
Sales Taxes: 7.90
Total: 98.38
```

## Assumptions

The brief does not settle these points. Each one has a test.

### Tax

- **Exempt products are only the ones in the sample input:** `book`, `chocolate bar`, `box of chocolates`, `boxes of chocolates` and `packet of headache pills`. The brief names categories (books, food, medical products) but gives no catalog, so every other product pays basic sales tax. To exempt more products, add them to `EXEMPT_PRODUCTS`.
- **An exempt name must match the whole description.** `book cover` is not a book, so it pays basic sales tax.
- **Product names ignore capitalization when matching.** `Book` is exempt like `book`.
- **Rates are added before rounding.** An imported, taxable item at 0.30 pays 15% = 0.045, rounded up to 0.05. Rounding each tax separately would give 0.10.
- **Tax is rounded per unit, then multiplied by the quantity.** `3 imported boxes of chocolates at 11.25` pays 3 × 0.60 = 1.80, not 1.70.
- **Money is exact.** All amounts are integer cents, never floats, so large prices keep every cent.

### Input

- **Line format:** `<quantity> <product> at <price>`.
- **Quantity** is a whole number of 1 or more.
- **Price** has at most 2 decimal places. Short prices are accepted: `12` is 12.00, `12.5` is 12.50, and `.50` is 0.50.
- **The word `imported`** marks an imported item only when it comes right after the quantity, as in every sample. It ignores capitalization (`IMPORTED`). Elsewhere in the name, it is part of the product name.
- **`at`** must be lowercase.
- **Blank and whitespace-only lines** are skipped. A missing final newline is accepted.
- **Extra spaces and tabs** between words count as one space.
- **An empty basket** prints `Sales Taxes: 0.00` and `Total: 0.00`.

### Output

- **The receipt prints product names as typed,** except for spacing and the import marker. The program removes `imported` from the name and prints it in lowercase at the front: `1 IMPORTED Box of Chocolates` prints as `1 imported Box of Chocolates`.

### Invalid input

- **One bad line rejects the whole basket.** A partial receipt could look correct when it is not.
- **Every bad line is reported**, on standard error, with its line number. Blank lines count in the numbering, so the number matches the line in the file. The program prints no receipt and exits with status 1.

```text
Error: 2 invalid lines
Each line must be "<quantity> <product> at <price>", with a quantity of 1 or more and a price like 12.49.
Line 2: 0 music CD at 14.99
Line 4: 1 imported bottle of perfume
```

## Design

One file, [sales_tax.rb](sales_tax.rb). Each line of input moves through these functions:

| Function | Signature | Job |
|---|---|---|
| `parse_line` | String -> Purchase or nil | Read one line. Return nil if it is invalid. |
| `tax_percent` | Purchase -> Integer | Combined rate: basic tax plus import duty. |
| `unit_tax` | Cents Integer -> Cents | Tax on one unit, rounded up to 0.05. |
| `charge` | Purchase -> Charge | Tax and total for all units. |
| `receipt` | Array of Charge -> String | The printed receipt. |
| `invalid_lines_message` | Hash of Integer to String -> String | The error report. |

The tax rules (rates, exempt products, the 0.05 increment) are constants at the top of the file. The data definitions (`Purchase`, `Charge`, `Cents`, `Quantity`) are documented there too.

## Tests

- [acceptance_test.rb](acceptance_test.rb) runs the real program: basket text in, receipt or error out. It includes the three sample baskets from the brief.
- [unit_test.rb](unit_test.rb) tests each function directly, including the rounding boundaries (0.49, 0.50, 0.51) and the cases the acceptance tests could miss.
- [TESTS.md](TESTS.md) is the test list used during development.

The work followed acceptance test-driven development. Each behavior started with a failing acceptance test, committed on its own as `(red)`. Unit tests then drove each function until the acceptance test passed. The commit history shows each step.

A unit test was kept only when it catches a mistake the acceptance tests miss. To check, I planted the mistake in a scratch copy and ran the suite. For example, rounding basic tax and import duty separately passes all three sample baskets, but fails `ChargeTest#test_adds_rates_before_rounding`.

## Decisions and trade-offs

- **One file, plain functions, `Data` value objects.** The program is small, so a single file is easiest to read. I would split it into a `lib/` directory with a module if it grew.
- **Integer cents, not `Float` or `BigDecimal`.** Integers are exact and need no library. Prices are parsed straight from the text into cents.
- **Exact product list, not keywords.** Matching keywords such as "chocolate" would also exempt "chocolate-scented candle". An explicit list is wrong only by omission, and the fix is one line.
- **Reject the whole basket on a bad line.** A receipt that silently skips an item looks correct but is not.

## Known limitations

- **The exempt list is not a catalog.** A real system would classify products from a product database, not from the name.
- **Input is English and ASCII-oriented.** `imported` and `at` are fixed English words.
- **The receipt reorders `imported`** to the front of the name, as described above.

## AI usage

I built this with Claude Code, with the company's permission. I owned the requirements, the expected results and the design decisions: the data definitions, every assumption in this README, and the error format. Claude Code proposed and wrote the tests and code, one step at a time, and I approved each acceptance test and commit. I verified the work by running the suite after every step, checking the sample receipts against the brief, and planting mistakes in scratch copies to confirm the tests catch them. Commits made this way carry a `Co-Authored-By: Claude Code` trailer.
