import Component from "@glimmer/component";

export default class RjcFooter extends Component {
  <template>
    <footer class="rjc-footer">
      <div class="rjc-footer__inner">
        <div class="rjc-footer__brand">
          <img
            src="/plugins/rj-college/images/rjc-connect-emblem.png"
            alt="RJC Connect Logo"
            class="rjc-footer__emblem"
          />
          <div>
            <div class="rjc-footer__title">
              RJC Connect — Ramniranjan Jhunjhunwala College (Empowered Autonomous)
            </div>
            <div class="rjc-footer__sub">
              Hindi Vidya Prachar Samiti's · NAAC 'A' Grade · ESTD. 1963 · Ghatkopar, Mumbai
            </div>
          </div>
        </div>
        <div class="rjc-footer__meta">
          Built on Discourse (GPL-2.0) · College Forum Project
        </div>
      </div>
    </footer>
  </template>
}
