import Component from "@glimmer/component";

export default class RjcFooter extends Component {
  <template>
    <footer class="rjc-footer">
      <div class="rjc-footer__inner">
        <div class="rjc-footer__brand">
          <img
            src="/plugins/rj-college/images/rjc-emblem.png"
            alt="RJ College Official Emblem"
            class="rjc-footer__emblem"
          />
          <div>
            <div class="rjc-footer__title">
              Hindi Vidya Prachar Samiti&rsquo;s Ramniranjan Jhunjhunwala College of Arts, Science &amp; Commerce (Empowered Autonomous)
            </div>
            <div class="rjc-footer__sub">
              Department of Information Technology &middot; NAAC Re-Accredited &lsquo;A&rsquo; Grade &middot; ESTD. 1963 &middot; Ghatkopar (West), Mumbai &ndash; 400086
            </div>
          </div>
        </div>
        <div class="rjc-footer__meta">
          <strong>Ashnora</strong> &middot; IT Department
        </div>
      </div>
    </footer>
  </template>
}
