defmodule TodoWeb.ItemsLiveTest do
  use TodoWeb.ConnCase, async: true

  import Phoenix.LiveViewTest

  alias Todo.Items

  defp item!(title, done \\ false) do
    {:ok, item} = Items.create_item(%{"title" => title})
    {:ok, item} = Items.set_done(item.id, done)
    item
  end

  defp open(conn, path \\ ~p"/") do
    {:ok, view, _html} = live(conn, path)
    view
  end

  defp add(view, title) do
    view |> form("#new-item", item: %{title: title}) |> render_submit()
  end

  defp choose_filter(view, filter) do
    view |> form("#filter", filter: filter) |> render_change()
  end

  defp checkbox(item), do: "#item-#{item.id}-done"
  defp delete_button(item), do: "#item-#{item.id}-delete"
  defp click(view, selector), do: view |> element(selector) |> render_click()

  defp listed?(view, item), do: has_element?(view, "#item-list > #item-#{item.id}")

  describe "the page" do
    test "shows the list and the theme switch, with a plain title", %{conn: conn} do
      item!("Buy milk")
      html = conn |> get(~p"/") |> html_response(200)
      document = LazyHTML.from_document(html)

      assert document |> LazyHTML.query("title") |> LazyHTML.text() == "Todo"
      assert document |> LazyHTML.query("#item-list label") |> LazyHTML.text() == "Buy milk"

      assert document |> LazyHTML.query("#theme input") |> LazyHTML.attribute("value") ==
               ["auto", "light", "dark"]
    end

    test "names each checkbox and delete button after its item", %{conn: conn} do
      item = item!("Buy milk")
      view = open(conn)

      assert has_element?(view, "label[for='item-#{item.id}-done']", "Buy milk")
      assert has_element?(view, delete_button(item), "Delete Buy milk")
    end

    test "shows a title as text, not as markup", %{conn: conn} do
      item!("<b id='bold'>Buy</b> milk")
      refute has_element?(open(conn), "#bold")
    end
  end

  defp submission_id(view) do
    [key] =
      view
      |> render()
      |> LazyHTML.from_document()
      |> LazyHTML.query("#new-item input[type=hidden][name='item[submission_id]']")
      |> LazyHTML.attribute("value")

    key
  end

  describe "adding" do
    test "recovering a submitted form after a lost reply does not add the item again", %{
      conn: conn
    } do
      view = open(conn)
      key = submission_id(view)
      attrs = %{"title" => "Buy milk", "submission_id" => key}
      render_submit(view, "add", %{"item" => attrs})
      assert [original] = Items.list_items(:all)

      recovered = open(conn)
      render_change(recovered, "validate", %{"item" => attrs})
      assert submission_id(recovered) == key
      add(recovered, "Buy milk")
      assert_redirect(recovered, "/")
      assert [^original] = Items.list_items(:all)

      fresh = open(conn)
      refute submission_id(fresh) == key
      refute has_element?(fresh, "#item_title[value='Buy milk']")
      add(fresh, "Buy milk")
      assert [^original, %{title: "Buy milk"}] = Items.list_items(:all)
    end

    # Long polling: the answer is lost, and the browser sends the form again by itself.
    test "a form sent twice from one page draws the whole page again", %{conn: conn} do
      {:ok, view, _html} = live(conn, "/?filter=active")
      attrs = %{"title" => "Buy milk", "submission_id" => submission_id(view)}
      render_submit(view, "add", %{"item" => attrs})
      render_submit(view, "add", %{"item" => attrs})
      assert_redirect(view, "/?filter=active")
      assert [%{title: "Buy milk"}] = Items.list_items(:all)
    end

    test "reusing a submitted form for different text needs confirmation", %{conn: conn} do
      view = open(conn)
      key = submission_id(view)
      add(view, "First")
      render_submit(view, "add", %{"item" => %{"title" => "Second", "submission_id" => key}})
      assert has_element?(view, "#new-item", "Review and submit again.")
      assert [%{title: "First"}] = Items.list_items(:all)
      add(view, "Second")
      assert [%{title: "First"}, %{title: "Second"}] = Items.list_items(:all)
    end

    test "puts the item on the list, counts it and clears the field", %{conn: conn} do
      view = open(conn)
      assert has_element?(view, "#no-items", "No items yet")

      view |> form("#new-item", item: %{title: "Buy milk"}) |> render_change()
      assert has_element?(view, "#item_title[value='Buy milk']")
      add(view, "Buy milk")

      assert has_element?(view, "#item-list label", "Buy milk")
      assert has_element?(view, "#items-left", "1 item left")
      refute has_element?(view, "#no-items")
      refute has_element?(view, "#item_title[value='Buy milk']")
    end

    test "shows the note under its item", %{conn: conn} do
      view = open(conn)
      view |> form("#new-item", item: %{title: "Buy milk", note: "Two litres"}) |> render_submit()

      assert has_element?(view, "#item-list li", "Two litres")
      refute has_element?(view, "#item_note[value='Two litres']")
    end

    test "a blank title shows an error on the field, and typing clears it", %{conn: conn} do
      view = open(conn)
      refute has_element?(view, "#item_title-errors")

      add(view, "   ")

      assert has_element?(view, "#item_title-errors", "Enter a title for the item.")
      assert has_element?(view, "#item_title[aria-invalid='true']")
      assert has_element?(view, "#no-items")

      view |> form("#new-item", item: %{title: "Buy"}) |> render_change()
      refute has_element?(view, "#item_title-errors")
    end

    test "a title that is too long shows an error on the field", %{conn: conn} do
      view = open(conn)
      add(view, String.duplicate("a", 201))

      assert has_element?(view, "#item_title-errors", "200 characters or fewer")
      assert Items.list_items(:all) == []
    end

    test "under the Done filter, goes back to All so the new item shows", %{conn: conn} do
      view = open(conn, ~p"/?filter=done")
      add(view, "Buy milk")

      assert_patch(view, ~p"/")
      assert has_element?(view, "#item-list label", "Buy milk")
    end
  end

  describe "ticking" do
    test "marks the item done and back, and keeps it after a reload", %{conn: conn} do
      item = item!("Buy milk")
      view = open(conn)

      click(view, checkbox(item))
      assert has_element?(view, checkbox(item) <> "[checked]")
      assert has_element?(view, "#items-left", "0 items left")
      assert has_element?(open(conn), checkbox(item) <> "[checked]")

      click(view, checkbox(item))
      refute has_element?(view, checkbox(item) <> "[checked]")
      assert has_element?(view, "#items-left", "1 item left")
    end

    test "takes the item out of the Active list", %{conn: conn} do
      item = item!("Buy milk")
      view = open(conn, ~p"/?filter=active")

      click(view, checkbox(item))

      refute listed?(view, item)
      assert has_element?(view, "#no-items", "Nothing left to do")
    end
  end

  describe "deleting" do
    test "asks first, naming the item, then deletes it", %{conn: conn} do
      item = item!("Buy milk")
      view = open(conn)

      click(view, delete_button(item))
      assert has_element?(view, "#confirm-delete[data-armature-open='true']", "Buy milk")
      assert listed?(view, item)

      click(view, "#confirm-delete-confirm")
      assert has_element?(view, "#confirm-delete[data-armature-open='false']")
      refute listed?(view, item)
      assert has_element?(view, "#no-items", "No items yet")
    end

    test "cancelling keeps the item", %{conn: conn} do
      item = item!("Buy milk")
      view = open(conn)

      click(view, delete_button(item))
      click(view, "#confirm-delete-cancel")

      assert has_element?(view, "#confirm-delete[data-armature-open='false']")
      assert listed?(view, item)
    end
  end

  describe "an item already deleted in another tab" do
    setup %{conn: conn} do
      item = item!("Buy milk")
      %{item: item, view: open(conn)}
    end

    test "ticking it says so and takes it off the list", %{view: view, item: item} do
      :ok = Items.delete_item(item.id)
      click(view, checkbox(item))

      assert has_element?(view, "#toasts", "That item was already deleted.")
      refute listed?(view, item)
    end

    test "asking to delete it says so, with no question", %{view: view, item: item} do
      :ok = Items.delete_item(item.id)
      click(view, delete_button(item))

      assert has_element?(view, "#toasts", "That item was already deleted.")
      assert has_element?(view, "#confirm-delete[data-armature-open='false']")
      refute listed?(view, item)
    end

    test "confirming the delete says so and closes the question", %{view: view, item: item} do
      click(view, delete_button(item))
      :ok = Items.delete_item(item.id)
      click(view, "#confirm-delete-confirm")

      assert has_element?(view, "#toasts", "That item was already deleted.")
      assert has_element?(view, "#confirm-delete[data-armature-open='false']")
      refute listed?(view, item)
    end
  end

  describe "filtering" do
    test "shows All, Active or Done, and keeps the choice in the URL", %{conn: conn} do
      active = item!("Buy milk")
      done = item!("Call the bank", true)
      view = open(conn)
      assert listed?(view, active) and listed?(view, done)

      choose_filter(view, "active")
      assert_patch(view, ~p"/?filter=active")
      assert listed?(view, active) and not listed?(view, done)

      choose_filter(view, "done")
      assert_patch(view, ~p"/?filter=done")
      assert listed?(view, done) and not listed?(view, active)
      assert has_element?(view, "#items-left", "1 item left")

      choose_filter(view, "all")
      assert_patch(view, ~p"/")
      assert listed?(view, active) and listed?(view, done)
    end

    test "says when nothing matches", %{conn: conn} do
      item!("Buy milk")
      view = open(conn, ~p"/?filter=done")

      assert has_element?(view, "#filter-choice-done[checked]")
      assert has_element?(view, "#no-items", "Nothing done yet")
    end

    test "an unknown filter shows everything", %{conn: conn} do
      item = item!("Buy milk")
      view = open(conn, ~p"/?filter=nonsense")

      assert listed?(view, item)
      assert has_element?(view, "#filter-choice-all[checked]")
    end
  end
end
