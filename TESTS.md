# Test list

Add a line when you think of a case. Tick it when its test passes. Delete it when it no longer matters.

- **Acceptance** (`acceptance_test.rb`): tests the whole system, from basket text in to receipt out. One class per kind of purchase, one test per scenario.
- **Unit** (`unit_test.rb`): tests one function in the sequence `parse_line`, `charge`, `receipt`. One class per function.

## Acceptance

- [x] One domestic taxable item at 10%, no rounding: `1 music CD at 10.00` gives `11.00`, tax `1.00`
- [x] Tax rounds up to 5¢: `1 music CD at 14.99` gives `16.49`, tax `1.50`
- [x] Exempt item at 0%: `1 book at 12.49` gives `12.49`, tax `0.00`
- [x] Imported exempt item at 5%: `1 imported box of chocolates at 10.00` gives `10.50`, tax `0.50`
- [x] Imported taxable item at 15%: `1 imported bottle of perfume at 47.50` gives `54.65`, tax `7.15`
- [x] Quantity rounds per unit: `3 imported boxes of chocolates at 11.25` gives `35.55`, tax `1.80`
- [x] Sample basket 1
- [x] Sample basket 2
- [x] Sample basket 3

### Input and formatting (after the sample baskets)

Each item needs a decision before its test. Record the decision as an assumption in the README.

- [ ] Product names ignore capitalization: `1 Book at 12.49` is exempt, and the receipt keeps `Book`
- [ ] The import marker ignores capitalization: `1 Imported book at 10.00` is imported
- [ ] The import marker can appear anywhere: `1 box of imported chocolates at 11.25` is imported
- [ ] Extra spaces and tabs between words
- [ ] Blank lines and a missing final newline
- [ ] Prices without two decimal places: `12`, `12.5`, `.50`
- [ ] Invalid lines: no `at`, no quantity, negative or non-numeric values
- [ ] Empty basket prints `Sales Taxes: 0.00` and `Total: 0.00`
- [ ] Large quantities and prices keep exact cents

## Unit

### `parse_line`

- [x] `1 music CD at 10.00` gives quantity 1, `:domestic`, `music CD`, 1000¢
- [x] `12.49` gives 1249¢
- [x] `imported box of chocolates` gives `:imported`, and the description loses the word `imported`

### `charge`

- [x] 10% on 1000¢ gives tax 100¢
- [x] 0% at 1249¢: tax stays 0¢, not rounded up to 5¢
- [x] 10% at the 5¢ boundaries: 49¢, 50¢ and 51¢ give tax 5¢, 5¢ and 10¢
- [x] 5% rounding: 1125¢ gives tax 60¢ (56.25¢ rounded up)
- [x] 15% rounding: 4750¢ gives tax 715¢ (712.5¢ rounded up)
- [x] Rates are added before rounding: imported pen at 30¢ gives tax 5¢, not 10¢
- [x] Rounding happens per unit: 3 × 1125¢ at 5% gives tax 180¢, not 170¢ (covered by `ImportedPurchaseTest#test_several_units`)
- [ ] Exempt names match whole words: `book cover` is taxed at 10%

### `receipt`

- [x] One charge gives the item line, `Sales Taxes:` and `Total:`
- [ ] Amounts under $1 keep the leading zero: 85¢ prints as `0.85`

## Open questions

- Does `book cover` count as a book? (This list assumes it doesn't.)
- Should an invalid line stop the whole receipt, or only skip that line? What does the error message say?
