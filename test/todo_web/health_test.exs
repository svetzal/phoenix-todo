defmodule TodoWeb.HealthTest do
  use TodoWeb.ConnCase, async: true

  test "answers ready", %{conn: conn} do
    conn = get(conn, "/health/ready")
    assert response(conn, 200) == "ready"
  end

  test "refuses other methods", %{conn: conn} do
    assert conn |> post("/health/ready") |> response(405) == ""
  end
end
