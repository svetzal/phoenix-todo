defmodule TodoWeb.Health do
  @moduledoc """
  Answers `GET /health/ready` with 200 and `ready` once the endpoint serves.
  Roost sends traffic to a new release only after this answers.
  """
  @behaviour Plug
  import Plug.Conn

  @impl true
  def init(opts), do: opts

  @impl true
  def call(conn, _opts) do
    conn
    |> put_resp_content_type("text/plain")
    |> send_resp(200, "ready")
  end
end
