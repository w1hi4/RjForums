import Component from "@glimmer/component";

export default class RjcLoginHero extends Component {
  <template>
    <div class="rjc-hero">
      <img
        src="/plugins/rj-college/images/rjc-connect-emblem.png"
        alt="RJC Connect Logo"
        class="rjc-hero__emblem"
      />
      <div class="rjc-hero__motto">RJC Connect · Department of Information Technology</div>
      <div class="rjc-hero__trust">Ramniranjan Jhunjhunwala College (Empowered Autonomous)</div>
      <h1 class="rjc-hero__college">
        Official IT Department Forum
      </h1>
      <div class="rjc-hero__badges">
        <span class="rjc-pill --crimson">M.Sc. IT &amp; B.Sc. IT</span>
        <span class="rjc-pill --navy">IT Faculty</span>
        <span class="rjc-pill --gold">IT Alumni</span>
      </div>
    </div>
  </template>
}
