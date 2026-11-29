require "test_helper"

class RecurringTransactionsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:family_admin)
    @family = families(:dylan_family)
  end

  test "index shows two empty boxes when nothing is set up" do
    get recurring_transactions_path

    assert_response :success
    assert_select "[data-recurring-templates-target='list'] [data-recurring-templates-target='box']", count: 2
    assert_select "input[name='recurring_templates[][amount]'][inputmode='decimal']"
  end

  test "update_templates saves the boxes" do
    patch update_templates_recurring_transactions_path, params: {
      recurring_templates: [
        { name: "Rent", amount: "800", category_id: categories(:food_and_drink).id },
        { amount: "", category_id: "" }
      ]
    }

    assert_redirected_to recurring_transactions_path
    assert_equal [ [ "Rent", 800 ] ], @family.recurring_templates.pluck(:name, :amount)

    get recurring_transactions_path
    assert_select "[data-recurring-templates-target='list'] [data-recurring-templates-target='box']", count: 1
    assert_select "input[name='recurring_templates[][name]'][value='Rent']"
  end
end
