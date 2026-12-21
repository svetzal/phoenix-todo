defmodule TodoWeb.Router do
  use TodoWeb, :router

  pipeline :browser do
    plug :accepts, ["html"]
    plug :fetch_session
    plug :fetch_live_flash
    plug :put_root_layout, html: {TodoWeb.Layouts, :root}
    plug :protect_from_forgery

    # Every asset comes from this origin, so nothing else is allowed.
    plug :put_secure_browser_headers, %{
      "content-security-policy" =>
        "default-src 'self'; base-uri 'self'; form-action 'self'; frame-ancestors 'self'; object-src 'none'"
    }
  end

  # Outside the browser pipeline: Roost checks it before it sends traffic.
  get "/health/ready", TodoWeb.Health, :ready

  scope "/", TodoWeb do
    pipe_through :browser

    live "/", ItemsLive
  end
end
