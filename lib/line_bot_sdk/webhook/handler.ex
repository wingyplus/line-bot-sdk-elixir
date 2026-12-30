defmodule LINE.Bot.Webhook.Handler do
  @moduledoc """
  A behaviour for modules that handle verified webhook payloads.

  Pass the module to `LINE.Bot.Webhook.Plug` with the `:handler` option:

      defmodule MyBot.WebhookHandler do
        @behaviour LINE.Bot.Webhook.Handler

        @impl true
        def handle_webhook(%LINE.Bot.Webhook.Model.CallbackRequest{events: events}) do
          Enum.each(events, &handle_event/1)
        end

        defp handle_event(_event), do: :ok
      end
  """

  alias LINE.Bot.Webhook.Model.CallbackRequest

  @doc """
  Handles a webhook payload whose signature has been verified.

  It runs in the request process, before the response is sent. The return value is
  ignored. An exception is not rescued, so the request fails as it would in any other plug.
  """
  @callback handle_webhook(payload :: %CallbackRequest{}) :: any()
end
