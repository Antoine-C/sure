require "test_helper"

class BudgetsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in users(:family_admin)
    @family = families(:dylan_family)
  end

  test "update_period saves a free start and end date" do
    travel_to Date.new(2026, 12, 23) do
      patch period_budget_path("dec-2026"), params: { budget: { start_date: "2026-12-21", end_date: "2027-01-25" } }

      budget = @family.budgets.find_by!(start_date: Date.new(2026, 12, 21))
      assert_equal Date.new(2027, 1, 25), budget.end_date
      assert_redirected_to edit_budget_path(budget)

      get budgets_path
      assert_redirected_to budget_path("dec-2026")
    end
  end

  test "update_period rejects an end before the start" do
    travel_to Date.new(2026, 12, 23) do
      patch period_budget_path("dec-2026"), params: { budget: { start_date: "2026-12-21", end_date: "2026-12-01" } }

      assert_redirected_to edit_budget_path("dec-2026")
      assert flash[:alert].present?
      assert_equal Date.new(2026, 12, 31), @family.budgets.find_by!(start_date: Date.new(2026, 12, 1)).end_date
    end
  end

  test "edit page renders both period dates" do
    travel_to Date.new(2026, 12, 23) do
      get edit_budget_path("dec-2026")

      assert_select "input[type=date][name='budget[start_date]'][value='2026-12-01']"
      assert_select "input[type=date][name='budget[end_date]'][value='2026-12-31']"
    end
  end
end
