import Component from "@glimmer/component";
import { on } from "@ember/modifier";
import { action } from "@ember/object";
import { service } from "@ember/service";
import { tracked } from "@glimmer/tracking";
import { i18n } from "discourse-i18n";
import {
  getPendingRollNumber,
  setPendingRollNumber,
} from "../../lib/rj-college-state";

export default class RjCollegeRollNumber extends Component {
  @service siteSettings;
  @tracked rollNumber = getPendingRollNumber();

  get enabled() {
    return this.siteSettings.rj_college_enabled;
  }

  get requireRollNumber() {
    return this.siteSettings.rj_college_require_roll_number;
  }

  get domain() {
    return this.siteSettings.rj_college_email_domain || "rjcollege.edu.in";
  }

  @action
  onRollNumberInput(event) {
    this.rollNumber = event.target.value;
    setPendingRollNumber(event.target.value);
  }

  <template>
    {{#if this.enabled}}
      <div class="rj-college-signup-fields">
        <p class="rj-college-email-hint">
          {{i18n "rj_college.signup.email_hint" domain=this.domain}}
        </p>
        {{#if this.requireRollNumber}}
          <div class="input-group rj-college-roll-number-group">
            <label class="rj-college-roll-label" for="rj-college-roll-number">
              {{i18n "rj_college.signup.roll_number_label"}} *
            </label>
            <input
              id="rj-college-roll-number"
              name="rj_college_roll_number"
              type="text"
              required
              autocomplete="off"
              value={{this.rollNumber}}
              placeholder={{i18n "rj_college.signup.roll_number_placeholder"}}
              class="rj-college-roll-input"
              {{on "input" this.onRollNumberInput}}
            />
          </div>
        {{/if}}
      </div>
    {{/if}}
  </template>
}
