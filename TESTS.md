# Test list

Add a line when you think of a case. Tick it when its test passes. Delete it when it no longer matters.

- Acceptance tests in `acceptance_test.rb` check the exit status and the receipt or error report for each basket.
- Unit tests in `unit_test.rb` check one function per test class.

## Acceptance

- [x] One domestic taxable item at 10%, no rounding: `1 music CD at 10.00` gives `11.00`, tax `1.00`
- [x] Tax rounds up to 5¢: `1 music CD at 14.99` gives `16.49`, tax `1.50`
- [x] Exempt item at 0%: `1 book at 12.49` gives `12.49`, tax `0.00`
- [x] Imported exempt item at 5%: `1 imported box of chocolates at 10.00` gives `10.50`, tax `0.50`
- [x] Imported taxable item at 15%: `1 imported bottle of perfume at 47.50` gives `54.65`, tax `7.15`
- [x] Round tax per unit. Three imported boxes of chocolates at `11.25` cost `35.55`, including `1.80` tax.
- [x] Sample basket 1 keeps the leading zero in `0.85` for the chocolate bar
- [x] Sample basket 2
- [x] Sample basket 3

### Input and formatting (after the sample baskets)

Each item needs a decision before its test. Record the decision as an assumption in the README.

- [x] Match `Book` and `IMPORTED Box of Chocolates` regardless of case. Print `Book` and `imported Box of Chocolates`.
- [x] `1 case for imported CDs at 10.00` keeps `imported` in the name and pays only `1.00` basic tax.
- [x] Only lowercase `at` separates the product and price. Reject `1 book AT 12.49` with no receipt.
- [x] Extra spaces and tabs between words
- [x] Blank lines and a missing final newline
- [x] Accept short prices `15`, `12.5` and `.50`
- [x] Leading zeros in prices are decimal: `010.00` and `1.08` total `11.08` for exempt items
- [x] Report both invalid lines (zero quantity and missing `at <price>`) and print no receipt.
- [x] Count blank lines when reporting the line number of an error.
- [x] Empty basket prints `Sales Taxes: 0.00` and `Total: 0.00`
- [x] Large quantities and prices keep exact cents

## Unit

### `parse_line`

- [x] `1 music CD at 10.00` gives quantity 1, `:domestic`, `music CD` and a price of `10.00`.
- [x] Read `12.49` as `BigDecimal('12.49')`.
- [x] `imported box of chocolates` gives `:imported`, and the description loses the word `imported`
- [x] Parse `15`, `12.5` and `.50` as `15.00`, `12.50` and `0.50`.
- [x] Recognize `IMPORTED` and preserve the capitalization of `Box of Chocolates`.
- [x] Collapse extra spaces and tabs in the product name.
- [x] Return `nil` for invalid quantities or prices (including `1e2`) and for lines missing a product, `at` or a price.

### `tax_percent`

- [x] A domestic `book` is exempt (0%).
- [x] `Book` is also exempt (0%).
- [x] A domestic `music CD` pays 10%.
- [x] An imported `box of chocolates` pays 5%.
- [x] An imported `bottle of perfume` pays 15%.
- [x] Exemptions match the whole description. A `book cover` pays 10%.

### `unit_tax`

- [x] At 10%, prices of `0.49`, `0.50` and `0.51` give tax of `0.05`, `0.05` and `0.10`.
- [x] At 5%, tax on `11.25` rounds up from `0.5625` to `0.60`.
- [x] At 15%, tax on `47.50` rounds up from `7.125` to `7.15`.

### `charge`

- [x] A domestic music CD at `10.00` incurs `1.00` tax and costs `11.00` in total.
- [x] Combine rates before rounding. An imported pen at `0.30` incurs `0.05` tax.

### `format_money`

- [x] Print `100000000000000000.01` with the final cent intact.

### `receipt`

- [x] One charge gives the item line, `Sales Taxes:` and `Total:`
- [x] An imported charge includes `imported` before the product name.

### `invalid_lines_message`

- [x] One invalid line produces `Error: 1 invalid line` and includes the original line number and text.
