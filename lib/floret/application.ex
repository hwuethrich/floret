defmodule Floret.Application do
  @moduledoc false
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      {Task.Supervisor, name: Floret.Sketches},
      Floret.Evaluator
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: Floret.Supervisor)
  end
end
