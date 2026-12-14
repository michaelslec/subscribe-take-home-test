# frozen_string_literal: true

# Constants

BASIC_TAX_PERCENT = 10
IMPORT_DUTY_PERCENT = 5
TAX_INCREMENT_CENTS = 5 # Round tax up to a multiple of this amount.
EXEMPT_PRODUCTS = [
  'book',
  'chocolate bar',
  'box of chocolates',
  'boxes of chocolates',
  'packet of headache pills'
].freeze

# Data definitions

# A Quantity is an Integer >= 1.

# Cents is an Integer >= 0.

# An ImportStatus is one of:
# - :domestic
# - :imported

# A Purchase is an item before tax.
# - quantity:      Quantity
# - import_status: ImportStatus
# - description:   String
# - shelf_price:   Cents, the price of one unit
Purchase = Data.define(:quantity, :import_status, :description, :shelf_price)

# A Charge is an item after tax.
# - quantity:      Quantity
# - import_status: ImportStatus
# - description:   String
# - tax:           Cents, the tax for all units
# - total:         Cents, the price of all units, tax included
Charge = Data.define(:quantity, :import_status, :description, :tax, :total)

# Functions

# String -> Purchase or nil
# Read one input line such as "1 music CD at 10.00".
# Return nil when the line does not fit that format.
# Extra spaces and tabs between words count as one space.
def parse_line(line)
  match = line.split.join(' ').match(/\A([1-9]\d*) ((?i:imported) )?(.+) at (\d*)(?:\.(\d{1,2}))?\z/)
  return nil unless match

  quantity, imported, description, dollars, cents = match.captures
  return nil if description.casecmp?('imported')

  # "12" has no cents, "12.5" has 50 cents, and ".50" has no dollars.
  dollars = dollars.empty? ? 0 : Integer(dollars, 10)
  cents = Integer(cents.to_s.ljust(2, '0'), 10)

  Purchase.new(
    quantity: Integer(quantity, 10),
    import_status: imported ? :imported : :domestic,
    description: description,
    shelf_price: (dollars * 100) + cents
  )
end

# Purchase -> Integer
# The combined tax rate for a purchase, in percent.
def tax_percent(purchase)
  rate = EXEMPT_PRODUCTS.include?(purchase.description.downcase) ? 0 : BASIC_TAX_PERCENT
  rate += IMPORT_DUTY_PERCENT if purchase.import_status == :imported
  rate
end

# Cents Integer -> Cents
# The tax on one unit at the given percent, rounded up to TAX_INCREMENT_CENTS.
def unit_tax(shelf_price, percent)
  (shelf_price * percent).ceildiv(100 * TAX_INCREMENT_CENTS) * TAX_INCREMENT_CENTS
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

# Array of Charge -> String
# Format each charge, then the sales taxes and total for the basket.
def receipt(charges)
  money = ->(cents) { format('%d.%02d', *cents.divmod(100)) }

  lines = charges.map do |c|
    name = c.import_status == :imported ? "imported #{c.description}" : c.description
    "#{c.quantity} #{name}: #{money.call(c.total)}"
  end
  lines << "Sales Taxes: #{money.call(charges.sum(&:tax))}"
  lines << "Total: #{money.call(charges.sum(&:total))}"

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
