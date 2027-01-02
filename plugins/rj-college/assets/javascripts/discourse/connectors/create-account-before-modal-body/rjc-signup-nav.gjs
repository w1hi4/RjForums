import Component from "@glimmer/component";
import { action } from "@ember/object";
import { service } from "@ember/service";

export default class RjcSignupNav extends Component {
  @service router;

  @action
  goHome(event) {
    event.preventDefault();
    window.location.href = "/";
  }

  @action
  goToLogin(event) {
    event.preventDefault();
    this.router.transitionTo("login");
  }

  <template>
    <nav class="rjc-auth-nav" aria-label="Signup navigation">
      <a href="/" class="rjc-auth-nav__back" {{on "click" this.goHome}}>
        <svg
          xmlns="http://www.w3.org/2000/svg"
          width="15"
          height="15"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          stroke-width="2.2"
          stroke-linecap="round"
          stroke-linejoin="round"
          aria-hidden="true"
        >
          <path d="m15 18-6-6 6-6"></path>
        </svg>
        <span>Back</span>
      </a>
      <a href="/login" class="rjc-auth-nav__alt" {{on "click" this.goToLogin}}>
        Sign in instead
      </a>
    </nav>
  </template>
}
