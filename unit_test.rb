# frozen_string_literal: true

require 'minitest/autorun'
require_relative 'sales_tax'

# Unit tests: one class per function under test.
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
end
