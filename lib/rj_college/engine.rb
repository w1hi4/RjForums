# frozen_string_literal: true

module ::RjCollege
  class Engine < ::Rails::Engine
    engine_name RjCollege::PLUGIN_NAME
    isolate_namespace RjCollege
    config.autoload_paths << File.join(config.root, "lib")
  end
end
