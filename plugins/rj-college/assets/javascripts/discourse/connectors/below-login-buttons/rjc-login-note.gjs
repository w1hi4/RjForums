import Component from "@glimmer/component";
import { service } from "@ember/service";

export default class RjcLoginNote extends Component {
  @service siteSettings;

  get domain() {
    return this.siteSettings.rj_college_email_domain || "rjcollege.edu.in";
  }

  <template>
    <div class="rjc-login-note">
      <strong>Student &amp; Faculty Access:</strong>
      Please sign up using your official
      <code>@{{this.domain}}</code>
      college email address. Every new account is reviewed and approved by an
      admin before login is enabled.
    </div>
  </template>
}
