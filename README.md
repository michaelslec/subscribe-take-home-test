# Sales tax receipts

This Ruby program reads a shopping basket from standard input and prints a receipt. Each line shows the total for that item, including sales tax and import duty.

## Quick start

Use Ruby 4.x with Bundler. I tested with Ruby 4.0.10, the version in `.ruby-version`. Ruby ships with `bigdecimal`, and Bundler uses the version in `Gemfile.lock`.

Run these commands from the project directory.

```sh
ruby --version
bundle install
bundle exec ruby sales_tax.rb < samples/basket3.txt
bundle exec rake test
```

### Sample basket and receipt

[samples/basket3.txt](samples/basket3.txt) lists one purchase per line. Each price is for one unit before tax.

```text
1 imported bottle of perfume at 27.99
1 bottle of perfume at 18.99
1 packet of headache pills at 9.75
3 imported boxes of chocolates at 11.25
```

The receipt shows 35.55 for all three boxes of chocolates, including 1.80 in duty.

```text
1 imported bottle of perfume: 32.19
1 bottle of perfume: 20.89
1 packet of headache pills: 9.75
3 imported boxes of chocolates: 35.55
Sales Taxes: 7.90
Total: 98.38
```

To run all three samples, use this shell loop.

```sh
for f in samples/*.txt; do bundle exec ruby sales_tax.rb < "$f"; echo; done
```

To type a basket, run `bundle exec ruby sales_tax.rb`. Press Ctrl-D on a new line when you're done.

## Tax and rounding

Basic sales tax is 10%. Books, food and medical products are exempt. The 5% import duty applies to all imports, even those exempt from basic tax.

The program applies the combined rate to one unit and rounds the tax up to the nearest 0.05. It then multiplies by the quantity. Each unit costs the same as it would if bought separately.

- **An imported pen at 0.30.** The combined rate of 15% gives 0.045 in tax, which rounds up to 0.05. Rounding the two taxes separately would charge 0.10.
- **Three imported boxes of chocolates at 11.25 each.** Duty on each box is 0.5625, which rounds up to 0.60. That's 1.80 in duty for three boxes. Rounding once on the full line would give 1.70.

## Input rules

Each purchase follows the format `<quantity> <product> at <price>`. Use lowercase `at`.

- **Quantity** must be a positive whole number without leading zeros.
- **Price** must be nonnegative with at most two decimal places. The program accepts `12`, `12.5` and `.50` and rejects scientific notation such as `1e2`.
- **Import duty** applies only when `imported` immediately follows the quantity. The marker is case-insensitive. The receipt prints `IMPORTED Book` as `imported Book`. In `case for imported CDs`, the word is part of the name.
- **Spaces and tabs** between words count as one space. The program skips blank lines and accepts a missing final newline. An empty basket prints `Sales Taxes: 0.00` and `Total: 0.00`.

### Invalid input

A single invalid line rejects the whole basket. The program reports every invalid line on standard error and exits with status 1 without printing a receipt. Line numbers include blank lines so they match the input file.

```text
Error: 2 invalid lines
Each line must be "<quantity> <product> at <price>", with a quantity of 1 or more and a price like 12.49.
Line 2: 0 music CD at 14.99
Line 4: 1 imported bottle of perfume
```

## Design choices

**Plain text.** I used the format from the brief so the sample baskets work unchanged. Standard input lets you type a basket or redirect a file.

**Exempt products.** The brief lists categories, but the input gives only product names. I kept the five exempt names from the samples in `EXEMPT_PRODUCTS` to avoid a separate configuration file. The names are `book`, `chocolate bar`, `box of chocolates`, `boxes of chocolates` and `packet of headache pills`.

The program matches the whole name, ignoring capitalization. For example, `Book` is exempt. Unlisted products such as `book cover` pay basic tax. Adding an exemption requires a code change. I would move the list to a file if it needed to change between releases.

**Money.** The parser reads prices directly into `BigDecimal`. The receipt formats dollars and cents separately because converting large amounts to `Float` can lose cents.

**Performance.** The program calculates tax once per purchase line. It buffers the basket to prevent partial receipts. Time and memory grow linearly with basket size.

### How a purchase becomes a receipt

[sales_tax.rb](sales_tax.rb) defines two types with Ruby's `Data.define`. A `Purchase` records the quantity and unit price before tax. A `Charge` holds the tax and total for all units on that line. In the signatures below, `Amount` means a nonnegative `BigDecimal` with at most two decimal places.

| Function | Signature | Job |
|---|---|---|
| `parse_line` | String -> Purchase or nil | Read one purchase or return `nil` for an invalid line. |
| `tax_percent` | Purchase -> Integer | Add the basic tax and import duty rates. |
| `unit_tax` | Amount, Integer -> Amount | Calculate tax on one unit, rounded up to the nearest 0.05. |
| `charge` | Purchase -> Charge | Calculate tax and total for all units. |
| `format_money` | Amount -> String | Show exactly two decimal places. |
| `receipt` | Array of Charge -> String | Format the item lines and basket totals. |
| `invalid_lines_message` | Hash of Integer to String -> String | List invalid lines by number. |

## Tests

```sh
bundle exec rake test        # all tests
bundle exec rake acceptance  # whole program: basket in, receipt out
bundle exec rake unit        # one function at a time
```

[acceptance_test.rb](acceptance_test.rb) runs the program and checks the sample receipts, error messages and exit status. [unit_test.rb](unit_test.rb) checks individual functions, including rounding at 0.49, 0.50 and 0.51.

I used acceptance test-driven development and tracked the cases in [TESTS.md](TESTS.md). I committed failing acceptance tests separately and marked those commits `(red)`.

I also introduced mistakes in a scratch copy to see which tests caught them. Rounding the two taxes separately passes all three sample baskets but fails `ChargeTest#test_adds_rates_before_rounding`.

## AI usage

I used Claude Code and Codex with the company's permission. I chose the assumptions, data definitions and error format. I set the expected results and approved each acceptance test and commit.

Claude Code helped me write the initial tests and implementation. I used Codex to review the code, add tests and switch to `BigDecimal`.
