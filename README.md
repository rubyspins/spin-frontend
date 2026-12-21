# spin-frontend

Shared Ruby scaffolding utilities for [spin-solid](https://github.com/rubyspins/spin-solid) and [spin-react](https://github.com/rubyspins/spin-react). No runtime gem dependencies.

The companion gems provide their own templates and frontend dependencies. This gem handles template manifests, project naming, staging and atomic publication, Road next steps, and guarded adoption into existing projects.

```ruby
require "spin_frontend"

generator = SpinFrontend::Generator.new(
  frontend_dir: "templates/frontend",
  road_dir: "templates/road",
  verbatim_files: ["pnpm-lock.yaml"]
)
generator.generate("my-app", dry_run: true)
```

Run `bin/check` to verify the library and installed gem.
