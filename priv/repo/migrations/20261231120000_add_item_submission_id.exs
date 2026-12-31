defmodule Todo.Repo.Migrations.AddItemSubmissionId do
  use Ecto.Migration

  def change do
    alter table(:items) do
      add :submission_id, :uuid
    end

    create unique_index(:items, [:submission_id])
  end
end
