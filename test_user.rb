require './config/environment'
app = Rails.application

# Try fetching user without auth
env = Rack::MockRequest.env_for(
  "/api/v1/user",
  "REQUEST_METHOD" => "GET"
)
status, headers, body = app.call(env)
puts "STATUS NO AUTH: #{status}"
body.each { |b| puts b }

