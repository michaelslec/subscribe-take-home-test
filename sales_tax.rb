# frozen_string_literal: true

require 'bigdecimal'

# Constants

BASIC_TAX_PERCENT = 10
IMPORT_DUTY_PERCENT = 5
TAX_INCREMENT = BigDecimal('0.05')
EXEMPT_PRODUCTS = [
  'book',
  'chocolate bar',
  'box of chocolates',
  'boxes of chocolates',
  'packet of headache pills'
].freeze

# Data definitions

# A Quantity is an Integer >= 1.

# An Amount is a nonnegative BigDecimal with at most two decimal places.

# An ImportStatus is one of:
# - :domestic
# - :imported

# A Purchase is an item before tax.
# - quantity:      Quantity
# - import_status: ImportStatus
# - description:   String
# - shelf_price:   Amount, the price of one unit
Purchase = Data.define(:quantity, :import_status, :description, :shelf_price)

# A Charge is an item after tax.
# - quantity:      Quantity
# - import_status: ImportStatus
# - description:   String
# - tax:           Amount, the tax for all units
# - total:         Amount, the price of all units, tax included
Charge = Data.define(:quantity, :import_status, :description, :tax, :total)

# Functions

# String -> Purchase or nil
# Read one input line such as "1 music CD at 10.00".
# Return nil when the line does not fit that format.
# Extra spaces and tabs between words count as one space.
def parse_line(line)
  match = line.split.join(' ').match(/\A([1-9]\d*) ((?i:imported) )?(.+) at (\d+|\d*\.\d{1,2})\z/)
  return nil unless match

  quantity, imported, description, price = match.captures
  return nil if description.casecmp?('imported')

  Purchase.new(
    quantity: Integer(quantity, 10),
    import_status: imported ? :imported : :domestic,
    description: description,
    shelf_price: BigDecimal(price)
  )
end

# Purchase -> Integer
# The combined tax rate for a purchase, in percent.
def tax_percent(purchase)
  rate = EXEMPT_PRODUCTS.include?(purchase.description.downcase) ? 0 : BASIC_TAX_PERCENT
  rate += IMPORT_DUTY_PERCENT if purchase.import_status == :imported
  rate
end

# Amount, Integer -> Amount
# Round up to a multiple of TAX_INCREMENT. Exact multiples stay unchanged.
def unit_tax(shelf_price, percent)
  tax = shelf_price * percent / 100
  (tax / TAX_INCREMENT).ceil * TAX_INCREMENT
end

# Purchase -> Charge
# Round tax before multiplying by quantity so each unit costs the same
# as it would if bought separately.
def charge(purchase)
  tax_per_unit = unit_tax(purchase.shelf_price, tax_percent(purchase))

  Charge.new(
    quantity: purchase.quantity,
    import_status: purchase.import_status,
    description: purchase.description,
    tax: purchase.quantity * tax_per_unit,
    total: purchase.quantity * (purchase.shelf_price + tax_per_unit)
  )
end

# Amount -> String
# Format the parts separately because %f converts to Float and can lose cents.
def format_money(amount)
  dollars, fraction = amount.divmod(1)
  format('%d.%02d', dollars, fraction * 100)
end

# Array of Charge -> String
# Format each charge, then the sales taxes and total for the basket.
def receipt(charges)
  lines = charges.map do |c|
    name = c.import_status == :imported ? "imported #{c.description}" : c.description
    "#{c.quantity} #{name}: #{format_money(c.total)}"
  end
  lines << "Sales Taxes: #{format_money(charges.sum(&:tax))}"
  lines << "Total: #{format_money(charges.sum(&:total))}"

  lines.map { |line| "#{line}\n" }.join
end

# Hash of Integer to String -> String
# The error report for invalid lines, keyed by line number.
def invalid_lines_message(bad_lines)
  count = bad_lines.size
  [
    "Error: #{count} invalid #{count == 1 ? 'line' : 'lines'}",
    'Each line must be "<quantity> <product> at <price>", ' \
    'with a quantity of 1 or more and a price like 12.49.',
    *bad_lines.map { |number, text| "Line #{number}: #{text}" }
  ].join("\n")
end

if __FILE__ == $PROGRAM_NAME
  lines = $stdin.each_line(chomp: true).with_index(1).to_h { |text, number| [number, text] }
  lines = lines.reject { |_number, text| text.strip.empty? }

  purchases = lines.transform_values { |text| parse_line(text) }
  bad_lines = lines.select { |number, _text| purchases[number].nil? }
  unless bad_lines.empty?
    warn invalid_lines_message(bad_lines)
    exit 1
  end

  print receipt(purchases.values.map { |purchase| charge(purchase) })
end
