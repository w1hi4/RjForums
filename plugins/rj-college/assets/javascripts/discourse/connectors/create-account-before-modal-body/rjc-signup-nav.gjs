import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";

export default class RjcSignupNav extends Component {
  @service router;

  @action
  goToLogin(event) {
    event.preventDefault();
    this.router.transitionTo("login");
  }

  <template>
    <div class="rjc-auth-switch">
      <span>Already have an account?</span>
      <a
        href="/login"
        class="rjc-auth-switch__link"
        {{on "click" this.goToLogin}}
      >
        Sign in
      </a>
    </div>
  </template>
}
