defmodule Todo.ItemsTest do
  use Todo.DataCase, async: true

  alias Todo.Items

  defp item!(title, done \\ false) do
    {:ok, item} = Items.create_item(%{"title" => title})
    {:ok, item} = Items.set_done(item.id, done)
    item
  end

  defp titles(filter), do: Enum.map(Items.list_items(filter), & &1.title)

  describe "create_item/1" do
    test "a retry returns the stored item without changing its completion state" do
      attrs = %{
        "title" => "Collect parcel",
        "submission_id" => "20000000-0000-4000-8000-000000000001"
      }

      assert {:ok, item} = Items.create_item(attrs)
      assert {:ok, completed} = Items.set_done(item.id, true)
      assert {:replayed, ^completed} = Items.create_item(attrs)
      assert [^completed] = Items.list_items(:all)
    end

    test "saves an item that is not done" do
      assert {:ok, %{title: "Buy milk", done: false}} =
               Items.create_item(%{"title" => "Buy milk"})

      assert titles(:all) == ["Buy milk"]
    end

    test "removes the spaces around the title" do
      assert {:ok, %{title: "Buy milk"}} = Items.create_item(%{"title" => "  Buy milk \n"})
    end

    test "rejects a missing, empty or blank title" do
      for attrs <- [%{}, %{"title" => ""}, %{"title" => "   "}] do
        assert {:error, changeset} = Items.create_item(attrs)
        assert errors_on(changeset) == %{title: ["Enter a title for the item."]}
      end

      assert titles(:all) == []
    end

    test "accepts 200 characters after trimming and rejects 201" do
      longest = String.duplicate("é", 200)

      assert {:ok, %{title: ^longest}} = Items.create_item(%{"title" => " #{longest} "})
      assert {:error, changeset} = Items.create_item(%{"title" => longest <> "é"})
      assert errors_on(changeset) == %{title: ["Keep the title to 200 characters or fewer."]}
    end

    test "keeps a note without the spaces around it, and needs none" do
      assert {:ok, %{note: "Two litres"}} =
               Items.create_item(%{"title" => "Buy milk", "note" => " Two litres "})

      assert {:ok, %{note: nil}} = Items.create_item(%{"title" => "Buy milk", "note" => ""})
      assert {:ok, %{note: nil}} = Items.create_item(%{"title" => "Buy milk"})
    end

    test "accepts a note of 500 characters and rejects 501" do
      longest = String.duplicate("é", 500)
      attrs = %{"title" => "Buy milk", "note" => longest}

      assert {:ok, %{note: ^longest}} = Items.create_item(attrs)
      assert {:error, changeset} = Items.create_item(%{attrs | "note" => longest <> "é"})
      assert errors_on(changeset) == %{note: ["Keep the note to 500 characters or fewer."]}
    end

    test "a new item cannot be created already done" do
      assert {:ok, %{done: false}} = Items.create_item(%{"title" => "Buy milk", "done" => "true"})
    end
  end

  test "list_items/1 filters, oldest first" do
    item!("First")
    item!("Second", true)
    item!("Third")

    assert titles(:all) == ["First", "Second", "Third"]
    assert titles(:active) == ["First", "Third"]
    assert titles(:done) == ["Second"]
  end

  test "count_items/0 counts each state" do
    assert Items.count_items() == %{active: 0, done: 0}

    item!("First")
    item!("Second", true)
    item!("Third")

    assert Items.count_items() == %{active: 2, done: 1}
  end

  test "set_done/2 sets the state, and setting it again changes nothing" do
    item = item!("Buy milk")

    assert {:ok, %{done: true}} = Items.set_done(item.id, true)
    assert {:ok, %{done: true}} = Items.set_done(item.id, true)
    assert {:ok, %{done: false}} = Items.set_done(item.id, false)
  end

  test "delete_item/1 removes only that item" do
    item = item!("Buy milk")
    item!("Call the bank")

    assert :ok = Items.delete_item(item.id)
    assert titles(:all) == ["Call the bank"]
  end

  test "a deleted item is not found" do
    item = item!("Buy milk")
    :ok = Items.delete_item(item.id)

    assert {:error, :not_found} = Items.fetch_item(item.id)
    assert {:error, :not_found} = Items.set_done(item.id, true)
    assert {:error, :not_found} = Items.delete_item(item.id)
  end
end
