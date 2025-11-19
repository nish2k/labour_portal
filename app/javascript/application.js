// app/javascript/application.js

// Configure your import map in config/importmap.rb. Read more: https://github.com/rails/importmap-rails
import "@hotwired/turbo-rails"
import "controllers"

// Import Bootstrap (included in Tabler but we need to initialize it)
import * as bootstrap from "bootstrap"

// Make bootstrap globally available
window.bootstrap = bootstrap