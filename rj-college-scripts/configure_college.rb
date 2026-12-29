# frozen_string_literal: true

require "yaml"

config_path = ENV.fetch("COLLEGE_CONFIG_PATH", "/src/plugins/rj-college/../../config/college_setup.yml")
unless File.exist?(config_path)
  config_path = "/college_config/college_setup.yml"
end

config = YAML.safe_load(File.read(config_path))

puts "Applying college site settings..."
config["site_settings"].each do |key, value|
  if SiteSetting.respond_to?("#{key}=")
    SiteSetting.public_send("#{key}=", value)
    puts "  #{key} = #{value.inspect}"
  else
    puts "  WARNING: unknown setting #{key}"
  end
end

system_user = Discourse.system_user

puts "Ensuring categories exist..."
config["categories"].each do |attrs|
  cat = Category.find_by(slug: attrs["slug"]) || Category.find_by(name: attrs["name"])
  if cat
    puts "  Category exists: #{cat.name}"
  else
    cat =
      Category.create!(
        name: attrs["name"],
        slug: attrs["slug"],
        color: attrs["color"],
        text_color: "FFFFFF",
        description: attrs["description"],
        user: system_user,
      )
    puts "  Created category: #{cat.name} (id=#{cat.id})"
  end
end

puts "Ensuring groups exist..."
config["groups"].each do |attrs|
  grp = Group.find_by(name: attrs["name"])
  if grp
    puts "  Group exists: #{grp.name}"
  else
    grp =
      Group.create!(
        name: attrs["name"],
        full_name: attrs["full_name"],
        bio_raw: attrs["bio_raw"],
        visibility_level: Group.visibility_levels[:members],
      )
    puts "  Created group: #{grp.name} (id=#{grp.id})"
  end
end

puts "Done configuring college forum!"
