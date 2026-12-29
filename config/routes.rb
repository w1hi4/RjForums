# frozen_string_literal: true

RjCollege::Engine.routes.draw do
  get "/" => "/admin/plugins#index", constraints: AdminConstraint.new
  get "/roster" => "admin#roster", constraints: AdminConstraint.new
  post "/import" => "admin#import", constraints: AdminConstraint.new
  delete "/roster/:id" => "admin#destroy_roster_entry", constraints: AdminConstraint.new
  get "/verifications" => "admin#verifications", constraints: AdminConstraint.new
end

Discourse::Application.routes.draw do
  mount ::RjCollege::Engine, at: "/admin/plugins/rj-college"
end
