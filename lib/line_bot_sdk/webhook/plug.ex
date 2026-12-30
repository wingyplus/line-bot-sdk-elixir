defmodule LINE.Bot.Webhook.Plug do
  @moduledoc """
  A Plug for handling LINE Bot webhook requests.

  This plug verifies the request signature, parses the JSON body,
  and assigns `events` and `destination` to the connection.

  ## Usage

      plug LINE.Bot.Webhook.Plug, channel_secret: "your_channel_secret"

  The `channel_secret` option also accepts an `{module, function, arguments}` tuple
  to resolve the secret at runtime:

      plug LINE.Bot.Webhook.Plug, channel_secret: {System, :fetch_env!, ["LINE_CHANNEL_SECRET"]}

  On success, `conn.assigns.webhook_payload` will contain the `CallbackRequest` struct.
  On failure, the plug responds with 401 and halts the connection.

  ## Handling a path

  With `:path` and `:handler`, the plug serves the webhook endpoint by itself:

      plug LINE.Bot.Webhook.Plug,
        path: "/callback",
        handler: MyBot.WebhookHandler,
        channel_secret: {System, :fetch_env!, ["LINE_CHANNEL_SECRET"]}

  ## Options

    * `:channel_secret` - required. A string or an `{module, function, arguments}` tuple.

    * `:path` - the request path to handle, such as `"/callback"`. Only `POST` requests to
      exactly this path are processed. Any other request passes through untouched, with its
      body unread. Under `forward`, the path is relative to the forwarded prefix. Without
      this option, every request is processed.

    * `:handler` - a module implementing `LINE.Bot.Webhook.Handler`. It is called with the
      verified payload, then the plug responds with 200 and halts the connection. Without
      this option, the connection continues down the pipeline.
  """

  import Plug.Conn

  alias LINE.Bot.Webhook
  alias LINE.Bot.Webhook.Model.CallbackRequest
  alias LINE.Bot.Deserializer

  @behaviour Plug

  @impl true
  def init(opts) do
    channel_secret =
      Keyword.get(opts, :channel_secret) ||
        raise ArgumentError, "expected :channel_secret option"

    %{
      channel_secret: channel_secret,
      path_info: opts |> Keyword.get(:path) |> split_path(),
      handler: opts |> Keyword.get(:handler) |> validate_handler()
    }
  end

  @impl true
  def call(conn, %{path_info: path_info} = opts) do
    if path_info == nil or (conn.method == "POST" and conn.path_info == path_info) do
      process(conn, opts)
    else
      conn
    end
  end

  defp process(conn, %{channel_secret: channel_secret, handler: handler}) do
    channel_secret = resolve_channel_secret(channel_secret)

    with [signature | _] <- get_req_header(conn, "x-line-signature"),
         {:ok, body, conn} <- read_body(conn),
         true <- Webhook.signature_valid?(channel_secret, signature, body),
         {:ok, body_params} <- JSON.decode(body) do
      callback_request = Deserializer.decode(body_params, CallbackRequest)

      conn
      |> Map.put(:body_params, body_params)
      |> assign(:webhook_payload, callback_request)
      |> handle(handler)
    else
      _ ->
        conn
        |> send_resp(401, "Unauthorized")
        |> halt()
    end
  end

  defp handle(conn, nil), do: conn

  defp handle(conn, handler) do
    handler.handle_webhook(conn.assigns.webhook_payload)

    conn
    |> send_resp(200, "OK")
    |> halt()
  end

  defp split_path(nil), do: nil
  defp split_path("/" <> _ = path), do: String.split(path, "/", trim: true)

  defp split_path(path) do
    raise ArgumentError,
          "expected :path to be a string starting with \"/\", got: #{inspect(path)}"
  end

  defp validate_handler(handler) when is_atom(handler) and not is_boolean(handler), do: handler

  defp validate_handler(handler) do
    raise ArgumentError, "expected :handler to be a module, got: #{inspect(handler)}"
  end

  defp resolve_channel_secret({m, f, a}), do: apply(m, f, a)
  defp resolve_channel_secret(secret) when is_binary(secret), do: secret
end
