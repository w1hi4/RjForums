import Component from "@glimmer/component";
import { service } from "@ember/service";

export default class RjcLoginNote extends Component {
  @service siteSettings;

  get domain() {
    return this.siteSettings.rj_college_email_domain || "rjcollege.edu.in";
  }

  <template>
    <p class="rjc-login-note">
      Access is restricted to verified <strong>@{{this.domain}}</strong> accounts.
    </p>
  </template>
}
