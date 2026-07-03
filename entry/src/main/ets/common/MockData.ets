// MockData.ets — no-database acceptance data for HarmonyOS NEXT testing.
// This is product-data for emulator/manual acceptance when no backend DB is available.
// It is deliberately separated from ApiClient so real backend mode can be re-enabled later.

import { CourseDTO, StudentDTO, TaskDTO } from './ApiClient';

export interface MockAccount {
  email: string;
  password: string;
  role: string;
  name: string;
  subtitle: string;
}

export interface MockMetric {
  label: string;
  value: string;
  trend: string;
}

export interface MockFeedItem {
  title: string;
  detail: string;
  tag: string;
}

export const MOCK_TEST_ACCOUNTS: MockAccount[] = [
  {
    email: 'student@nexus.edu',
    password: 'Nexus@2026',
    role: 'student',
    name: '林同学',
    subtitle: '软件工程 2026 · 学生端',
  },
  {
    email: 'teacher@nexus.edu',
    password: 'Nexus@2026',
    role: 'teacher',
    name: '周老师',
    subtitle: '数据结构课堂 · 教师/教室端',
  },
  {
    email: 'admin@nexus.edu',
    password: 'Nexus@2026',
    role: 'admin',
    name: '平台管理员',
    subtitle: '教务治理与内容审核 · 管理端',
  },
];

const STUDENT_METRICS: MockMetric[] = [
  { label: '今日待办', value: '3', trend: '1 个任务 18:00 截止' },
  { label: '课程进度', value: '76%', trend: '较上周 +8%' },
  { label: '掌握薄弱点', value: '5', trend: '优先复习图与动态规划' },
];

const TEACHER_METRICS: MockMetric[] = [
  { label: '进行中课堂', value: '4', trend: '2 个班级今日有课' },
  { label: '待批改', value: '28', trend: '实验报告 16 份' },
  { label: '风险学生', value: '6', trend: '3 人连续缺勤' },
];

const ADMIN_METRICS: MockMetric[] = [
  { label: '活跃用户', value: '1,286', trend: '今日登录 +12%' },
  { label: '待审核内容', value: '19', trend: '资源 11 · 讨论 8' },
  { label: '异常事件', value: '4', trend: '含 1 个高优先级' },
];

const STUDENT_FEED: MockFeedItem[] = [
  { title: '继续学习：图的最短路径', detail: '已学 42 分钟，建议完成 3 道巩固题。', tag: '课程' },
  { title: '实验三：Dijkstra 可视化', detail: '提交窗口开启，支持代码与说明文档。', tag: '任务' },
  { title: 'AI 辅导建议', detail: '你在松弛操作上有 2 个常见误区。', tag: '辅导' },
];

const MOCK_STUDENT_PROFILE: StudentDTO = {
  id: 'student-001',
  email: 'student@nexus.edu',
  role: 'student',
  trust_level: 4,
  reputation_score: 128,
  profile_json: new Object(),
  created_at: '2026-01-01T00:00:00Z',
};

const MOCK_STUDENT_COURSES: CourseDTO[] = [
  {
    id: 'course-data-structures',
    name: '数据结构与算法',
    teacher_id: 'teacher-001',
    status: '进行中 · 76%',
    created_at: '2026-02-20T00:00:00Z',
  },
  {
    id: 'course-python-ai',
    name: 'Python 智能学习实践',
    teacher_id: 'teacher-002',
    status: '本周有 2 个新资源',
    created_at: '2026-02-22T00:00:00Z',
  },
  {
    id: 'course-database',
    name: '数据库系统训练',
    teacher_id: 'teacher-003',
    status: '待完成实验报告',
    created_at: '2026-03-01T00:00:00Z',
  },
];

const MOCK_STUDENT_TASKS: TaskDTO[] = [
  {
    id: 'task-dijkstra-lab',
    course_id: '数据结构与算法',
    type: '实验',
    title: '实验三：Dijkstra 可视化',
    description: '提交代码、运行截图与简短说明。',
    deadline: '今天 18:00',
    submission_config: new Object(),
  },
  {
    id: 'task-graph-quiz',
    course_id: '数据结构与算法',
    type: '测验',
    title: '图论基础随堂测验',
    description: '覆盖 BFS、DFS、最短路径基础概念。',
    deadline: '明天 10:00',
    submission_config: new Object(),
  },
  {
    id: 'task-db-review',
    course_id: '数据库系统训练',
    type: '复盘',
    title: 'SQL 查询优化错题复盘',
    description: '根据 AI 反馈修正常见查询计划误区。',
    deadline: '周五 23:00',
    submission_config: new Object(),
  },
];

const TEACHER_FEED: MockFeedItem[] = [
  { title: '数据结构 A 班课堂风险', detail: '6 名学生近两次测验低于 60 分。', tag: '课堂' },
  { title: '实验三待批改', detail: '16 份待评分，AI 已生成初评建议。', tag: '批改' },
  { title: '随堂投票结果', detail: '拓扑排序概念题正确率 68%。', tag: '互动' },
];

const ADMIN_FEED: MockFeedItem[] = [
  { title: '2026 春季学期配置', detail: '12 个行政班已同步，2 个班待确认。', tag: '教务' },
  { title: '资源审核队列', detail: '11 条资源待审核，含 2 条重复内容提示。', tag: '审核' },
  { title: '账号安全提示', detail: '检测到 4 次异常登录尝试，已进入审计列表。', tag: '安全' },
];

export class MockDataStore {
  static authenticate(email: string, password: string): MockAccount | null {
    const normalized = email.trim().toLowerCase();
    for (const account of MOCK_TEST_ACCOUNTS) {
      if (account.email === normalized && account.password === password) {
        return account;
      }
    }
    return null;
  }

  static getMetrics(role: string): MockMetric[] {
    if (role === 'admin') {
      return ADMIN_METRICS;
    }
    if (role === 'teacher') {
      return TEACHER_METRICS;
    }
    return STUDENT_METRICS;
  }

  static getFeed(role: string): MockFeedItem[] {
    if (role === 'admin') {
      return ADMIN_FEED;
    }
    if (role === 'teacher') {
      return TEACHER_FEED;
    }
    return STUDENT_FEED;
  }

  static getStudentProfile(): StudentDTO {
    return MOCK_STUDENT_PROFILE;
  }

  static getStudentCourses(): CourseDTO[] {
    return MOCK_STUDENT_COURSES;
  }

  static getStudentTasks(): TaskDTO[] {
    return MOCK_STUDENT_TASKS;
  }
}
