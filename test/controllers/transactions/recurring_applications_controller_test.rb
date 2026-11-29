require "test_helper"

class Transactions::RecurringApplicationsControllerTest < ActionDispatch::IntegrationTest
  setup do
    sign_in @user = users(:family_admin)
    @family = families(:dylan_family)
    @account = accounts(:depository)
    @family.recurring_templates.create!(amount: 1200, currency: "USD", category: categories(:food_and_drink), position: 0)
    @family.recurring_templates.create!(name: "Gym", amount: 50, currency: "USD", position: 1)
  end

  test "new shows a summary of the transactions to add" do
    get new_transactions_recurring_application_path

    assert_response :success
    assert_select "li", text: /#{categories(:food_and_drink).name}/
    assert_select "li", text: /Gym/
    assert_select "input[type='date'][name='recurring_application[date]']"
    assert_select "button[type='submit']", text: "Add 2 transactions"
  end

  test "create adds the transactions on the chosen account and date" do
    date = 2.days.ago.to_date

    assert_difference -> { @account.entries.count }, 2 do
      post transactions_recurring_application_path, params: {
        recurring_application: { account_id: @account.id, date: date.iso8601 }
      }
    end

    assert_redirected_to transactions_path
    assert_equal [ date ], @account.entries.order(created_at: :desc).limit(2).pluck(:date).uniq
  end

  test "create rejects an account outside the family" do
    other_account = families(:empty).accounts.create!(name: "Other", balance: 0, currency: "USD", accountable: Depository.new)

    assert_no_difference -> { Entry.count } do
      post transactions_recurring_application_path, params: {
        recurring_application: { account_id: other_account.id, date: Date.current.iso8601 }
      }
    end
  end
end
