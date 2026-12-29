import Component from "@glimmer/component";
import { service } from "@ember/service";

export default class RjcLoginNote extends Component {
  @service siteSettings;

  get domain() {
    return this.siteSettings.rj_college_email_domain || "rjcollege.edu.in";
  }

  <template>
    <div class="rjc-login-note">
      <strong>IT Department Access Only:</strong>
      Please sign up using your official
      <code>@{{this.domain}}</code>
      college email address. Only verified M.Sc. IT, B.Sc. IT students, IT
      faculty, and IT alumni are approved by the admin.
    </div>
  </template>
}
