# frozen_string_literal: true

require 'minitest/autorun'
require_relative 'sales_tax'

# Unit tests: one class per function under test.
class ParseLineTest < Minitest::Test
  def test_domestic_purchase
    assert_equal Purchase.new(
      quantity: 1,
      import_status: :domestic,
      description: 'music CD',
      shelf_price: 10_00
    ), parse_line('1 music CD at 10.00')
  end

  def test_price_with_nonzero_cents
    assert_equal 12_49, parse_line('2 book at 12.49').shelf_price
  end
end

class ChargeTest < Minitest::Test
  def test_basic_tax_on_domestic_taxable_purchase
    purchase = Purchase.new(
      quantity: 1,
      import_status: :domestic,
      description: 'music CD',
      shelf_price: 10_00
    )

    assert_equal Charge.new(quantity: 1, description: 'music CD', tax: 1_00, total: 11_00),
                 charge(purchase)
  end

  def test_basic_tax_rounds_up_at_five_cent_boundaries
    assert_equal 5, charge(purchase(shelf_price: 49)).tax
    assert_equal 5, charge(purchase(shelf_price: 50)).tax
    assert_equal 10, charge(purchase(shelf_price: 51)).tax
  end

  private

  # A domestic, taxable, single-unit purchase at the given price.
  def purchase(shelf_price:)
    Purchase.new(quantity: 1, import_status: :domestic, description: 'music CD', shelf_price:)
  end
end

class ReceiptTest < Minitest::Test
  def test_one_charge
    charges = [Charge.new(quantity: 1, description: 'music CD', tax: 1_00, total: 11_00)]

    assert_equal <<~RECEIPT, receipt(charges)
      1 music CD: 11.00
      Sales Taxes: 1.00
      Total: 11.00
    RECEIPT
  end
end
