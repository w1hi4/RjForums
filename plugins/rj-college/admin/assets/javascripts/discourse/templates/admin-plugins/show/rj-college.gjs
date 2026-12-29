import RjCollegeAdminPanel from "discourse/plugins/rj-college/discourse/components/rj-college-admin-panel";

export default <template>
  <RjCollegeAdminPanel
    @roster={{@model.roster}}
    @verifications={{@model.verifications}}
  />
</template>
