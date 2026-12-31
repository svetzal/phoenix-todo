defmodule TodoWeb.ItemsLive do
  @moduledoc """
  The to-do list. The filter lives in the URL, so a reload keeps it.
  """
  use TodoWeb, :live_view

  alias Todo.Items

  @impl true
  def mount(_params, _session, socket) do
    {:ok, socket |> assign(:deleting, nil) |> assign_form(Items.change_item())}
  end

  @impl true
  def handle_params(params, _uri, socket) do
    {:noreply, socket |> assign(:filter, parse_filter(params["filter"])) |> load_items()}
  end

  @impl true
  def handle_event("validate", %{"item" => attrs}, socket) do
    {:noreply, assign_form(socket, %{Items.change_item(attrs) | action: :validate})}
  end

  def handle_event("add", %{"item" => attrs}, socket) do
    case Items.create_item(attrs) do
      {:ok, _item} ->
        {:noreply, socket |> assign_form(Items.change_item()) |> show_new_item()}

      # The page sent this form again, so it did not get the first answer. Over
      # long polling it then misses every change in that answer, and would keep the
      # old text beside a new submission_id. Draw the whole page again instead.
      {:replayed, _item} ->
        {:noreply, push_navigate(socket, to: filter_path(new_item_filter(socket)))}

      {:error, changeset} ->
        {:noreply, assign_form(socket, changeset)}
    end
  end

  def handle_event("filter", %{"filter" => filter}, socket) do
    {:noreply, push_patch(socket, to: filter_path(parse_filter(filter)))}
  end

  def handle_event("set_done", %{"id" => id, "done" => done}, socket) do
    case Items.set_done(id, done) do
      {:ok, _item} -> {:noreply, load_items(socket)}
      {:error, :not_found} -> {:noreply, item_gone(socket)}
    end
  end

  def handle_event("ask_delete", %{"id" => id}, socket) do
    case Items.fetch_item(id) do
      {:ok, item} -> {:noreply, assign(socket, :deleting, item)}
      {:error, :not_found} -> {:noreply, item_gone(socket)}
    end
  end

  def handle_event("cancel_delete", _params, socket) do
    {:noreply, assign(socket, :deleting, nil)}
  end

  def handle_event("delete", %{"id" => id}, socket) do
    socket = assign(socket, :deleting, nil)

    case Items.delete_item(id) do
      :ok -> {:noreply, load_items(socket)}
      {:error, :not_found} -> {:noreply, item_gone(socket)}
    end
  end

  defp parse_filter("active"), do: :active
  defp parse_filter("done"), do: :done
  defp parse_filter(_all_or_unknown), do: :all

  defp filter_path(:all), do: ~p"/"
  defp filter_path(filter), do: ~p"/?#{[filter: filter]}"

  defp assign_form(socket, changeset), do: assign(socket, :form, to_form(changeset))

  defp show_new_item(%{assigns: %{filter: filter}} = socket) do
    case new_item_filter(socket) do
      ^filter -> load_items(socket)
      other -> push_patch(socket, to: filter_path(other))
    end
  end

  # A new item is not done, so the Done filter would hide it.
  defp new_item_filter(%{assigns: %{filter: :done}}), do: :all
  defp new_item_filter(%{assigns: %{filter: filter}}), do: filter

  defp item_gone(socket) do
    socket
    |> put_flash(:info, "That item was already deleted.")
    |> load_items()
  end

  # A plain keyed list, not a stream: resetting a stream rebuilds its rows, and
  # the checkbox a person just ticked would lose keyboard focus.
  defp load_items(%{assigns: %{filter: filter}} = socket) do
    socket
    |> assign(:counts, Items.count_items())
    |> assign(:items, Items.list_items(filter))
  end

  defp items_left(1), do: "1 item left"
  defp items_left(count), do: "#{count} items left"

  # Why the list is empty. Every item is done when Active is empty, and none is
  # when Done is, unless there are no items at all.
  attr :filter, :atom, required: true
  attr :counts, :map, required: true

  defp no_items(%{counts: %{active: 0, done: 0}} = assigns) do
    ~H"""
    <.empty_state id="no-items" title="No items yet">
      Add the first thing you need to do.
    </.empty_state>
    """
  end

  defp no_items(%{filter: :active} = assigns) do
    ~H"""
    <.empty_state id="no-items" title="Nothing left to do">
      Every item on the list is done.
    </.empty_state>
    """
  end

  defp no_items(%{filter: :done} = assigns) do
    ~H"""
    <.empty_state id="no-items" title="Nothing done yet">
      Tick an item and it appears here.
    </.empty_state>
    """
  end

  # Under the Active and Done filters a ticked or unticked item leaves the
  # list, and its checkbox with it, so keyboard focus moves to the list.
  defp set_done(item, filter) do
    js = JS.push("set_done", value: %{id: item.id, done: !item.done})
    if filter == :all, do: js, else: JS.focus(js, to: "#items")
  end

  @impl true
  def render(assigns) do
    ~H"""
    <Layouts.app flash={@flash}>
      <.page_heading id="page-title" title="What needs doing">
        <:actions>
          <p id="items-left" class="todo-count" role="status">{items_left(@counts.active)}</p>
        </:actions>
      </.page_heading>

      <.form for={@form} id="new-item" phx-change="validate" phx-submit="add">
        <input type="hidden" name={@form[:submission_id].name} value={@form[:submission_id].value} />
        <.stack>
          <.field field={@form[:title]} label="New item" autocomplete="off" />
          <.field field={@form[:note]} label="Note (optional)" autocomplete="off">
            <:trailing><.button type="submit">Add</.button></:trailing>
          </.field>
        </.stack>
      </.form>

      <.panel id="items" heading="Items" tabindex="-1">
        <:actions>
          <.form for={%{}} id="filter" phx-change="filter">
            <.segmented_control
              id="filter-choice"
              label="Show"
              name="filter"
              options={[{"All", "all"}, {"Active", "active"}, {"Done", "done"}]}
              value={to_string(@filter)}
            />
          </.form>
        </:actions>

        <ul :if={@items != []} id="item-list" class="todo-list">
          <li :for={item <- @items} :key={item.id} id={"item-#{item.id}"} data-done={item.done}>
            <.field
              id={"item-#{item.id}-done"}
              type="checkbox"
              label={item.title}
              hint={item.note}
              checked={item.done}
              autocomplete="off"
              phx-click={set_done(item, @filter)}
            />
            <.icon_button
              id={"item-#{item.id}-delete"}
              icon="trash-2"
              label={"Delete #{item.title}"}
              phx-click={JS.push("ask_delete", value: %{id: item.id})}
            />
          </li>
        </ul>

        <.no_items :if={@items == []} filter={@filter} counts={@counts} />
      </.panel>

      <.confirm_dialog
        id="confirm-delete"
        open={@deleting != nil}
        title="Delete this item?"
        confirm_label="Delete"
        tone="error"
        on_confirm={JS.push("delete", value: %{id: @deleting && @deleting.id})}
        on_cancel="cancel_delete"
        return_focus="items"
      >
        <p>
          <strong :if={@deleting}>{@deleting.title}</strong> will be removed. This cannot be undone.
        </p>
      </.confirm_dialog>
    </Layouts.app>
    """
  end
end
