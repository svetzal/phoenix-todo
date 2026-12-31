defmodule Todo.Items do
  @moduledoc """
  The items on the to-do list.

  Functions that take an id return `{:error, :not_found}` when the item is
  gone, because another tab may have deleted it.
  """
  import Ecto.Query

  alias Todo.Items.Item
  alias Todo.Repo

  @type filter :: :all | :active | :done
  @type counts :: %{active: non_neg_integer(), done: non_neg_integer()}

  @doc "The items that match `filter`, oldest first."
  @spec list_items(filter()) :: [Item.t()]
  def list_items(filter) do
    Item |> matching(filter) |> order_by(:id) |> Repo.all()
  end

  defp matching(query, :all), do: query
  defp matching(query, :active), do: where(query, done: false)
  defp matching(query, :done), do: where(query, done: true)

  @doc "How many items are still to do and how many are done."
  @spec count_items() :: counts()
  def count_items do
    Repo.one!(
      from item in Item,
        select: %{
          active: filter(count(), not item.done),
          done: filter(count(), item.done)
        }
    )
  end

  @spec fetch_item(integer()) :: {:ok, Item.t()} | {:error, :not_found}
  def fetch_item(id) do
    case Repo.get(Item, id) do
      nil -> {:error, :not_found}
      item -> {:ok, item}
    end
  end

  @doc "A changeset for the new item form."
  @spec change_item(map()) :: Ecto.Changeset.t()
  def change_item(attrs \\ %{}),
    do: Item.changeset(%Item{submission_id: Ecto.UUID.generate()}, attrs)

  @doc """
  Saves a new item. A form that is sent again gives `{:replayed, item}` with the
  item from the first time, and saves nothing.
  """
  @spec create_item(map()) ::
          {:ok, Item.t()} | {:replayed, Item.t()} | {:error, Ecto.Changeset.t()}
  def create_item(attrs) do
    changeset = change_item(attrs)

    case Repo.insert(changeset, on_conflict: :nothing, conflict_target: :submission_id) do
      {:ok, %Item{id: nil} = attempted} -> replay(attempted, changeset)
      result -> result
    end
  end

  defp replay(%Item{submission_id: key, title: title, note: note}, changeset) do
    case Repo.get_by(Item, submission_id: key) do
      %Item{title: ^title, note: ^note} = original ->
        {:replayed, original}

      _ ->
        conflict =
          changeset
          |> Ecto.Changeset.put_change(:submission_id, Ecto.UUID.generate())
          |> Ecto.Changeset.add_error(
            :title,
            "This form was already submitted. Review and submit again."
          )

        {:error, %{conflict | action: :insert}}
    end
  end

  @doc """
  Marks an item done or not done. It sets the state rather than flipping it,
  so a tab that shows an old state cannot undo what another tab did.
  """
  @spec set_done(integer(), boolean()) :: {:ok, Item.t()} | {:error, :not_found}
  def set_done(id, done) do
    with {:ok, item} <- fetch_item(id),
         changeset = Ecto.Changeset.change(item, done: done),
         {:ok, item} <- Repo.update(changeset, stale_error_field: :id) do
      {:ok, item}
    else
      # A stale update means the item was deleted after it was read.
      {:error, _reason} -> {:error, :not_found}
    end
  end

  @spec delete_item(integer()) :: :ok | {:error, :not_found}
  def delete_item(id) do
    case Repo.delete_all(where(Item, id: ^id)) do
      {1, _} -> :ok
      {0, _} -> {:error, :not_found}
    end
  end
end
