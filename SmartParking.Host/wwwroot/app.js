(() => {
    const narrow = matchMedia("(max-width: 1100px)");
    const collapseKey = "smartparking.sidebar.collapsed";
    const byId = id => document.getElementById(id);

    function setMenu(open) {
        const sidebar = byId("sidebar");
        if (!sidebar) return;
        sidebar.inert = narrow.matches && !open;
        sidebar.classList.toggle("is-open", open);
        byId("sidebarOverlay").hidden = !open;
        byId("btnMobileMenu").setAttribute("aria-expanded", String(open));
        document.documentElement.classList.toggle("menu-open", open);
    }

    function syncLayout() {
        document.documentElement.classList.remove("menu-open");
        setMenu(false);
        const collapsed = !narrow.matches && localStorage.getItem(collapseKey) === "1";
        byId("app")?.classList.toggle("has-collapsed", collapsed);
        byId("btnCollapse")?.setAttribute("aria-label", collapsed ? "Expand sidebar" : "Collapse sidebar");
    }

    document.addEventListener("click", event => {
        if (event.target.closest("#btnMobileMenu") && narrow.matches) {
            setMenu(true);
            byId("sidebar").querySelector("a.is-active, a")?.focus();
        } else if (event.target.closest("#btnCollapse") && !narrow.matches) {
            localStorage.setItem(collapseKey, byId("app").classList.contains("has-collapsed") ? "0" : "1");
            syncLayout();
        } else if (event.target.closest("#sidebarOverlay, #nav a")) {
            setMenu(false);
        }
    });
    document.addEventListener("keydown", event => {
        if (event.key === "Escape" && byId("sidebar")?.classList.contains("is-open")) {
            setMenu(false);
            byId("btnMobileMenu").focus();
        }
    });
    narrow.addEventListener("change", syncLayout);
    document.addEventListener("DOMContentLoaded", () => {
        syncLayout();
        window.Blazor?.addEventListener("enhancedload", syncLayout);
    });
})();
