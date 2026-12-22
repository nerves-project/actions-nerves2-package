defmodule Mix.Tasks.Nerves.Action.Stage do
  @moduledoc "Stage the selected Nerves package's build outputs for deployment."
  use Mix.Task

  @requirements ["deps.loadpaths"]
  # This task is loaded with elixir -r before the project's dependencies.
  @compile {:no_warn_undefined, [Nerves, Nerves.Container, Nerves.MixUtils]}

  @impl Mix.Task
  def run([]) do
    package = Nerves.MixUtils.select_package!(Nerves.build_plan(), [])
    stage(package, "deploy/system", System.fetch_env!("GITHUB_OUTPUT"))
  end

  @doc false
  def stage(package, destination, output_path \\ nil) do
    if package.downloads == [] do
      Mix.raise("No artifact outputs found for #{package.app}")
    end

    artifacts = Path.join(destination, "artifacts")
    File.mkdir_p!(artifacts)

    Enum.each(package.downloads, fn download ->
      File.cp!(download.archive_path, Path.join(artifacts, download.filename))
    end)

    for filename <- ["checksum.exs", "CHANGELOG.md"] do
      File.cp!(Path.join(package.path, filename), Path.join(destination, filename))
    end

    # nerves_system_br writes build-info.json with the Buildroot output.
    # Systems on older nerves_system_br versions don't have it.
    build_info = Path.join([Nerves.Container.work_dir(package), "build", "build-info.json"])

    if File.exists?(build_info) do
      File.cp!(build_info, Path.join(destination, "build-info.json"))
    end

    if output_path do
      File.write!(output_path, "package-name=#{package.app}\n", [:append])
    end

    :ok
  end
end
