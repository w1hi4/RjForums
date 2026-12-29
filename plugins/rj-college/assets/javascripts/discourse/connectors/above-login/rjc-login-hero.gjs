import Component from "@glimmer/component";

export default class RjcLoginHero extends Component {
  <template>
    <div class="rjc-hero">
      <img
        src="/plugins/rj-college/images/rjc-emblem.png"
        alt="RJ College Official Emblem"
        class="rjc-hero__emblem"
      />
      <div class="rjc-hero__motto">विद्या अमृतं अश्नुते · ESTD. 1963</div>
      <div class="rjc-hero__trust">Hindi Vidya Prachar Samiti's</div>
      <h1 class="rjc-hero__college">
        Ramniranjan Jhunjhunwala College of Arts, Science &amp; Commerce
      </h1>
      <div class="rjc-hero__badges">
        <span class="rjc-pill --crimson">NAAC Re-Accredited 'A' Grade</span>
        <span class="rjc-pill --navy">Empowered Autonomous</span>
        <span class="rjc-pill --gold">Official Forum</span>
      </div>
    </div>
  </template>
}
