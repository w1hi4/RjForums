import Component from "@glimmer/component";
import { action } from "@ember/object";

export default class RjcLoginNav extends Component {
  @action
  goHome(event) {
    event.preventDefault();
    window.location.href = "/";
  }

  <template>
    <div class="rjc-auth-nav">
      <a href="/" class="rjc-auth-back-pill" {{on "click" this.goHome}}>
        <svg
          xmlns="http://www.w3.org/2000/svg"
          width="14"
          height="14"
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
    </div>
  </template>
}
