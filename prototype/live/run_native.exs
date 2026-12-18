source = File.read!("prototype/live/bench_sketch.exs")
{:ok, module} = Floret.Script.compile(source, file: "sketch.exs")
for r <- Floret.Script.run(module) do
  IO.puts(:io_lib.format("n=~5w step=~7wus view=~7wus compile=~8wus encode=~7wus bytes=~8w", [r.n, r.step_us, r.view_us, r.compile_us, r.encode_us, r.bytes]))
end
