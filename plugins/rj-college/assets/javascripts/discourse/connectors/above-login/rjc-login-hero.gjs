import Component from "@glimmer/component";

export default class RjcLoginHero extends Component {
  <template>
    <div class="rjc-hero">
      <img
        src="/plugins/rj-college/images/ashnora-mark.png"
        alt="Ashnora Logo"
        class="rjc-hero__emblem"
      />
      <div class="rjc-hero__motto">Ashnora · विद्या अमृतं अश्नुते</div>
      <div class="rjc-hero__trust">Department of Information Technology · RJ College</div>
      <h1 class="rjc-hero__college">
        Where the IT Department Meets, Builds &amp; Grows
      </h1>
      <div class="rjc-hero__badges">
        <span class="rjc-pill --crimson">M.Sc. IT &amp; B.Sc. IT</span>
        <span class="rjc-pill --navy">IT Faculty</span>
        <span class="rjc-pill --gold">IT Alumni</span>
      </div>
    </div>
  </template>
}
