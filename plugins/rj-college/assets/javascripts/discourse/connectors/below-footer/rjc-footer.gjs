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
              RJC Connect — Department of Information Technology
            </div>
            <div class="rjc-footer__sub">
              Ramniranjan Jhunjhunwala College (Empowered Autonomous) · M.Sc. IT &amp; B.Sc. IT · Ghatkopar, Mumbai
            </div>
          </div>
        </div>
        <div class="rjc-footer__meta">
          © RJC Connect · IT Department, RJ College
        </div>
      </div>
    </footer>
  </template>
}
