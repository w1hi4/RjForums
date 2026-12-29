export default {
  resource: "admin.adminPlugins.show",
  path: "/plugins",
  map() {
    this.route("rj-college-roster", { path: "roster" });
  },
};
