defmodule Pipette.Application do
  @moduledoc false
  use Application

  @impl true
  def start(_type, _args) do
    children = [
      {Task.Supervisor, name: Pipette.Sketches},
      Pipette.Evaluator
    ]

    Supervisor.start_link(children, strategy: :one_for_one, name: Pipette.Supervisor)
  end
end
