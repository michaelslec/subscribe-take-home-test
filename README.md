# Sales tax receipts

Reads a shopping basket on standard input and prints a receipt with sales tax and import duty.

## Quick start

Use Ruby 4.x with Bundler. The `.ruby-version` file selects Ruby 4.0.10 for version managers that support it. Ruby ships with `bigdecimal`, and Bundler uses the version in `Gemfile.lock`.

```sh
# From the project directory
ruby --version
bundle install

# Run one basket file
bundle exec ruby sales_tax.rb < samples/basket3.txt

# Run the three sample baskets from the brief
for f in samples/*.txt; do bundle exec ruby sales_tax.rb < "$f"; echo; done

# Type a basket, then press Ctrl-D
bundle exec ruby sales_tax.rb

# Run the tests
bundle exec rake test        # all tests
bundle exec rake acceptance  # whole program: basket in, receipt out
bundle exec rake unit        # one function at a time
```

A basket file has one purchase per line. [samples/basket3.txt](samples/basket3.txt):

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

The brief leaves these points open. Each one has a test.

### Tax

Basic sales tax is 10%. Import duty is 5% on every imported item. Tax rounds up to the nearest 0.05.

- **Only the products in the sample input are exempt:** `book`, `chocolate bar`, `box of chocolates`, `boxes of chocolates` and `packet of headache pills`. The brief names categories (books, food, medical products) but no catalog, so every other product pays basic sales tax. To exempt another product, add it to `EXEMPT_PRODUCTS`. I chose an exact list over keyword matching: a keyword such as "chocolate" would also exempt a chocolate-scented candle.
- **An exempt name must match the whole description,** ignoring capitalization. `Book` is exempt; `book cover` is not.
- **Tax is rounded once per unit.** Calculate the tax rate for the item, apply it to the price of one unit, round up, then multiply by the quantity.
  - The tax rate includes import duty before rounding: an imported, taxable pen at 0.30 pays 15% × 0.30 = 0.045, rounded to 0.05. Rounding basic tax and import duty separately would give 0.05 + 0.05 = 0.10.
  - Units do not combine before rounding: `3 imported boxes of chocolates at 11.25` pays 3 × 0.60 = 1.80 (5% × 11.25 = 0.5625, rounded to 0.60). Rounding the line total instead would give 5% × 33.75 = 1.6875, rounded to 1.70.
- **Money uses `BigDecimal`.** The parser reads prices directly from decimal strings. The receipt formats whole dollars and cents separately to keep every cent on large amounts.

### Input

- **Line format:** `<quantity> <product> at <price>`. The quantity is a whole number of 1 or more.
- **Prices are nonnegative decimals with at most two decimal places.** `12` means 12.00, `12.5` means 12.50, and `.50` means 0.50. The parser rejects scientific notation such as `1e2`.
- **`imported` marks an import only right after the quantity,** as in every sample. It ignores capitalization. Anywhere else, it is part of the product name.
- **`at` must be lowercase.**
- **Blank lines are skipped,** and extra spaces or tabs count as one space. A missing final newline is fine. An empty basket prints `Sales Taxes: 0.00` and `Total: 0.00`.

### Output

- **Product names print as typed,** except spacing and the import marker. `imported` is removed from the name and printed in lowercase at the front: `1 IMPORTED Box of Chocolates` prints as `1 imported Box of Chocolates`.

### Invalid input

- **One bad line rejects the whole basket,** because a receipt that skips an item would look correct when it is not. The program prints no receipt, reports every bad line on standard error and exits with status 1. Line numbers count blank lines, so they match the file.

```text
Error: 2 invalid lines
Each line must be "<quantity> <product> at <price>", with a quantity of 1 or more and a price like 12.49.
Line 2: 0 music CD at 14.99
Line 4: 1 imported bottle of perfume
```

## Design

[sales_tax.rb](sales_tax.rb) uses plain functions and `Data` value objects. Constants hold the tax rules. A `Purchase` describes an item before tax. A `Charge` holds the tax and total for all units. Each `Amount` is a nonnegative `BigDecimal` with at most two decimal places.

| Function | Signature | Job |
|---|---|---|
| `parse_line` | String -> Purchase or nil | Read one line. Return nil if it is invalid. |
| `tax_percent` | Purchase -> Integer | Basic tax plus import duty. |
| `unit_tax` | Amount, Integer -> Amount | Tax on one unit, rounded up to 0.05. |
| `charge` | Purchase -> Charge | Tax and total for all units. |
| `format_money` | Amount -> String | Show exactly two decimal places. |
| `receipt` | Array of Charge -> String | The printed receipt. |
| `invalid_lines_message` | Hash of Integer to String -> String | The error report. |

The program calculates tax once per purchase line and buffers the basket to prevent partial receipts. Time and memory grow linearly with basket size.

If the program grew, I would move it into a `lib/` directory under a module.

### Design choices

- **Plain text input.** I used the format from the brief so the sample baskets work unchanged. Standard input lets you type a basket or redirect a text file.
- **Exempt products in code.** I kept the five exempt product names in `EXEMPT_PRODUCTS` to avoid a separate configuration file. Adding an exemption requires a code change. I would move the list to a file if it needed to change between releases.

## Tests

- [acceptance_test.rb](acceptance_test.rb) runs the real program: basket in, receipt or error out. It includes the three sample baskets.
- [unit_test.rb](unit_test.rb) tests each function directly, including the rounding boundaries (0.49, 0.50, 0.51).
- [TESTS.md](TESTS.md) is the test list I kept during development.

I used acceptance test-driven development. Each behavior started as a failing acceptance test, committed alone and marked `(red)`. Unit tests then drove each function until it passed.

Some unit tests guard against mistakes the acceptance tests miss. To confirm each one, I planted the mistake in a scratch copy and ran the suite. For example, rounding basic tax and import duty separately passes all three sample baskets but fails `ChargeTest#test_adds_rates_before_rounding`.

## Known limitations

- **Exemptions depend on product names.** A real system would classify items from product data.
- **`imported` and `at` are fixed English words.**

## AI usage

I built this with Claude Code, with the company's permission. I owned the requirements, the expected results and the design: the data definitions, the assumptions above and the error format. Claude Code proposed and wrote the tests and code one step at a time, and I approved each acceptance test and commit. To verify the work, I ran the suite after every step, compared the sample receipts with the brief and planted mistakes to confirm the tests catch them. Commits made this way carry a `Co-Authored-By: Claude Code` trailer.
