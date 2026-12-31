
import { initAll } from 'govuk-frontend'
initAll();

import Rails from 'rails-ujs'
Rails.start();

import 'jquery'

global.$ = require("jquery");
global.jQuery = global.$;

import './module_loader'
import './radio_checkbox_module'
import './income'
import './radio_checkbox_module'
import './income'
import './savings'
import './evidence_confirmation'
import './equal_height_boxes'
import './cookies'
import './login'
import './close_alerts'
import './data_layer_push'
import './gtm_track_timestamps'
import './error_class_loader'
import './refund'
import './date_received_online'
import './permanent_delete'
import './freg'
import './fee_codes'

import "trix"
import "@rails/actiontext"
import './disable_editor_uploads'
