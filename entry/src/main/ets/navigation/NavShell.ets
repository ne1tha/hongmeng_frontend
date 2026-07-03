// NavShell.ets — W1 Foundation: Native shell, navigation, and role guard model.
//
// Defines the navigation and role-guard infrastructure for the HarmonyOS
// native app shell (tab/topbar/drawer navigation, routing, role guards).
//
// W0-ARCH v2 §1: Native core is mandatory for app shell, tab/topbar/drawer
// navigation, routing, and role guards. No ArkWeb in navigation surface.
//
// Phase A (shape_validated_host_static): Type-level design, host-test validation.
// Runtime navigation requires DevEco SDK / @kit.AbilityKit with @ohos.router.

// ============================================================================
// Role model
// ============================================================================

export enum AppRole {
  ANONYMOUS = 'anonymous',
  STUDENT = 'student',
  TEACHER = 'teacher',
  ADMIN = 'admin',
}

// ============================================================================
// Route definition — typed routes with role guard requirements
// ============================================================================

export interface AppRoute {
  /** Unique route identifier, used as router path. */
  id: string;
  /** Human-readable title for breadcrumbs / top bar. */
  title: string;
  /** The ArkTS page path, e.g. "pages/Index", "pages/LoginPage". */
  pagePath: string;
  /** Minimum role required to access this route. */
  minRole: AppRole;
  /** Whether this route requires authentication (has valid token session). */
  requiresAuth: boolean;
  /** Whether to show in tab bar / drawer. */
  showInNav: boolean;
  /** Parent route for back-navigation hierarchy. */
  parentId: string | null;
  /** Icon resource reference. */
  icon: string;
}

// ============================================================================
// Navigation shell state
// ============================================================================

export enum ShellTab {
  HOME = 'home',
  COURSES = 'courses',
  COMMUNITY = 'community',
  PROFILE = 'profile',
}

export interface NavShellState {
  currentRoute: string;
  currentTab: ShellTab;
  routeStack: string[];        // back stack of route IDs
  isDrawerOpen: boolean;
}

// ============================================================================
// Role guard — evaluates whether a role may access a route
// ============================================================================

export class RoleGuard {
  private roleHierarchy: AppRole[] = [
    AppRole.ANONYMOUS,
    AppRole.STUDENT,
    AppRole.TEACHER,
    AppRole.ADMIN,
  ];

  /**
   * Check if the given role is authorized for the required minimum role.
   */
  canAccess(userRole: AppRole, minRequiredRole: AppRole): boolean {
    const userIndex = this.roleHierarchy.indexOf(userRole);
    const requiredIndex = this.roleHierarchy.indexOf(minRequiredRole);
    if (userIndex === -1 || requiredIndex === -1) { return false; }
    return userIndex >= requiredIndex;
  }

  /**
   * Check if the route is accessible by the given role and auth state.
   */
  canAccessRoute(route: AppRoute, userRole: AppRole, isAuthenticated: boolean): boolean {
    if (route.requiresAuth && !isAuthenticated) { return false; }
    return this.canAccess(userRole, route.minRole);
  }

  /**
   * Filter routes visible to the given role for navigation rendering.
   */
  getVisibleRoutes(allRoutes: AppRoute[], userRole: AppRole, isAuthenticated: boolean): AppRoute[] {
    return allRoutes.filter(r => r.showInNav && this.canAccessRoute(r, userRole, isAuthenticated));
  }
}

// ============================================================================
// Route registry — defined routes for the HarmonyOS app
// ============================================================================

export const ROUTE_REGISTRY: AppRoute[] = [
  // Shell / landing
  { id: 'home', title: 'Home', pagePath: 'pages/Index', minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: true, parentId: null, icon: 'ic_home' },

  // Auth routes
  { id: 'login', title: 'Login', pagePath: 'pages/AuthLoginPage', minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false, parentId: null, icon: 'ic_login' },
  { id: 'register', title: 'Register', pagePath: 'pages/AuthRegisterPage', minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false, parentId: null, icon: 'ic_register' },
  { id: 'twoFactor', title: 'Two-Factor Auth', pagePath: 'pages/Auth2faVerifyPage', minRole: AppRole.ANONYMOUS, requiresAuth: false, showInNav: false, parentId: 'login', icon: 'ic_security' },

  // Courses
  { id: 'courses', title: 'Courses', pagePath: 'pages/CoursesPage', minRole: AppRole.STUDENT, requiresAuth: true, showInNav: true, parentId: null, icon: 'ic_courses' },
  { id: 'courseDetail', title: 'Course', pagePath: 'pages/CourseDetailPage', minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false, parentId: 'courses', icon: 'ic_course' },

  // Tasks
  { id: 'tasks', title: 'Tasks', pagePath: 'pages/TasksPage', minRole: AppRole.STUDENT, requiresAuth: true, showInNav: true, parentId: null, icon: 'ic_tasks' },
  { id: 'taskDetail', title: 'Task', pagePath: 'pages/TaskDetailPage', minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false, parentId: 'tasks', icon: 'ic_task' },

  // Community
  { id: 'community', title: 'Community', pagePath: 'pages/DiscussPage', minRole: AppRole.STUDENT, requiresAuth: true, showInNav: true, parentId: null, icon: 'ic_community' },

  // Profile / Settings
  { id: 'profile', title: 'Profile', pagePath: 'pages/SettingsPage', minRole: AppRole.STUDENT, requiresAuth: true, showInNav: true, parentId: null, icon: 'ic_profile' },
  { id: 'settings', title: 'Settings', pagePath: 'pages/SettingsPage', minRole: AppRole.STUDENT, requiresAuth: true, showInNav: false, parentId: 'profile', icon: 'ic_settings' },

  // Admin routes (in scope per W0-ARCH v2 §6)
  { id: 'adminDashboard', title: 'Admin', pagePath: 'pages/AdminDashboardPage', minRole: AppRole.ADMIN, requiresAuth: true, showInNav: true, parentId: null, icon: 'ic_admin' },
  { id: 'adminAcademicYears', title: 'Academic Years', pagePath: 'pages/AdminAcademicYearsPage', minRole: AppRole.ADMIN, requiresAuth: true, showInNav: false, parentId: 'adminDashboard', icon: 'ic_calendar' },
  { id: 'adminSemesters', title: 'Semesters', pagePath: 'pages/AdminSemestersPage', minRole: AppRole.ADMIN, requiresAuth: true, showInNav: false, parentId: 'adminDashboard', icon: 'ic_semester' },
  { id: 'adminStudents', title: 'Student Management', pagePath: 'pages/AdminStudentsPage', minRole: AppRole.ADMIN, requiresAuth: true, showInNav: false, parentId: 'adminDashboard', icon: 'ic_admin_students' },
  { id: 'adminModeration', title: 'Moderation', pagePath: 'pages/AdminModerationPage', minRole: AppRole.ADMIN, requiresAuth: true, showInNav: false, parentId: 'adminDashboard', icon: 'ic_moderation' },
];

// ============================================================================
// NavRouter — coordinates navigation state with role guard
// ============================================================================

export class NavRouter {
  private state: NavShellState;
  private roleGuard: RoleGuard;
  private currentRole: AppRole;
  private isAuthenticated: boolean;
  private routeRegistry: AppRoute[];

  constructor(initialRoute: string, initialRole: AppRole, routeRegistry: AppRoute[] = ROUTE_REGISTRY) {
    this.routeRegistry = routeRegistry;
    this.state = {
      currentRoute: initialRoute,
      currentTab: ShellTab.HOME,
      routeStack: [initialRoute],
      isDrawerOpen: false,
    };
    this.roleGuard = new RoleGuard();
    this.currentRole = initialRole;
    this.isAuthenticated = false;
  }

  getState(): NavShellState { return { ...this.state }; }
  getCurrentRole(): AppRole { return this.currentRole; }
  getRouteRegistry(): AppRoute[] { return [...this.routeRegistry]; }

  setAuth(role: AppRole, authenticated: boolean): void {
    this.currentRole = role;
    this.isAuthenticated = authenticated;
    // If current route is no longer accessible, redirect to home
    const currentRoute = this.routeRegistry.find(r => r.id === this.state.currentRoute);
    if (currentRoute && !this.roleGuard.canAccessRoute(currentRoute, this.currentRole, this.isAuthenticated)) {
      this.navigateTo('home');
    }
  }

  /** Navigate to a route, pushing onto back stack. Returns false if blocked by role guard. */
  navigateTo(routeId: string): boolean {
    const route = this.routeRegistry.find(r => r.id === routeId);
    if (!route) { return false; }
    if (!this.roleGuard.canAccessRoute(route, this.currentRole, this.isAuthenticated)) {
      return false;
    }
    this.state.routeStack.push(routeId);
    this.state.currentRoute = routeId;
    return true;
  }

  /** Go back one step in the stack. Returns false if at root. */
  goBack(): boolean {
    if (this.state.routeStack.length <= 1) { return false; }
    this.state.routeStack.pop();
    this.state.currentRoute = this.state.routeStack[this.state.routeStack.length - 1];
    return true;
  }

  switchTab(tab: ShellTab): void {
    this.state.currentTab = tab;
    // Map tabs to default routes
    const tabRoutes: Record<ShellTab, string> = {
      [ShellTab.HOME]: 'home',
      [ShellTab.COURSES]: 'courses',
      [ShellTab.COMMUNITY]: 'community',
      [ShellTab.PROFILE]: 'profile',
    };
    this.navigateTo(tabRoutes[tab]);
  }

  toggleDrawer(): void {
    this.state.isDrawerOpen = !this.state.isDrawerOpen;
  }

  /** Get routes visible in the current navigation (tab bar / drawer). */
  getVisibleNavRoutes(): AppRoute[] {
    return this.roleGuard.getVisibleRoutes(this.routeRegistry, this.currentRole, this.isAuthenticated);
  }
}
