require "test_helper"

class RecurringTemplateTest < ActiveSupport::TestCase
  setup do
    @family = families(:dylan_family)
    @account = accounts(:depository)
    @category = categories(:food_and_drink)
  end

  test "replace_for! replaces existing templates and skips empty rows" do
    @family.recurring_templates.create!(amount: 10, currency: "USD")

    RecurringTemplate.replace_for!(@family, [
      { amount: "1200", category_id: @category.id },
      { amount: "", category_id: categories(:income).id },
      { amount: "45.5", category_id: "" }
    ])

    templates = @family.recurring_templates.ordered
    assert_equal [ 1200, 45.5 ], templates.map(&:amount)
    assert_equal [ @category, nil ], templates.map(&:category)
    assert_equal [ @family.currency ], templates.map(&:currency).uniq
  end

  test "replace_for! rejects a category from another family" do
    other_category = families(:empty).categories.create!(name: "Other family category")

    assert_raises(ActiveRecord::RecordInvalid) do
      RecurringTemplate.replace_for!(@family, [ { amount: "10", category_id: other_category.id } ])
    end
  end

  test "apply_all! creates one categorized expense per template" do
    rent = @family.recurring_templates.create!(amount: 1200, currency: "USD", category: @category, position: 0)
    misc = @family.recurring_templates.create!(amount: 30, currency: "USD", position: 1)
    date = 3.days.ago.to_date

    entries = assert_difference -> { @account.entries.count }, 2 do
      RecurringTemplate.apply_all!([ rent, misc ], account: @account, date: date)
    end

    assert_equal [ @category.name, I18n.t("recurring_templates.default_name") ], entries.map(&:name)
    assert_equal [ 1200, 30 ], entries.map(&:amount)
    assert_equal [ date ], entries.map(&:date).uniq
    assert_equal [ @category, nil ], entries.map { |entry| entry.transaction.category }
    assert entries.all?(&:user_modified?)
  end
end
