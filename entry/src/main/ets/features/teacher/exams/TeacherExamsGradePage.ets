// TeacherExamsGradePage.ets — contract-backed exam grading surface.

import { ApiClient } from '../../../common/ApiClient';
import { TeacherLiveEndpoints, teacherBackendActionMessage, teacherMissingIdMessage } from '../TeacherLiveContract';

@Entry
@Component
struct TeacherExamsGradePage {
  private apiClient: ApiClient = new ApiClient();
  @State examId: string = '';
  @State questionId: string = '';
  @State submissionId: string = '';
  @State score: string = '0';
  @State feedback: string = '';
  @State isSubmitting: boolean = false;
  @State gradingRows: string[] = [];
  @State statusMessage: string = '';

  private async loadQuestionSubmissions(): Promise<void> {
    const eid = this.examId.trim();
    const qid = this.questionId.trim();
    if (eid.length === 0 || qid.length === 0) {
      this.statusMessage = teacherMissingIdMessage('考试题目提交列表');
      return;
    }
    const path = TeacherLiveEndpoints.EXAM_GRADING_QUESTION_SUBMISSIONS(eid, qid);
    this.statusMessage = teacherBackendActionMessage('GET', path);
    const resp = await this.apiClient.sendHttpRequest('GET', this.apiClient.buildUrl(path), this.apiClient.buildHeaders());
    if (resp !== null && resp.status === 200) {
      this.gradingRows = ['后端已返回该题提交列表；请选择真实 submission/question 后评分。'];
      this.statusMessage = '题目提交列表已从后端读取。';
    } else {
      this.gradingRows = [];
      this.statusMessage = `题目提交读取失败（HTTP ${resp === null ? 'network' : resp.status}），未展示本地假提交。`;
    }
  }

  private async submitQuestionGrade(): Promise<void> {
    const eid = this.examId.trim();
    const qid = this.questionId.trim();
    const sid = this.submissionId.trim();
    if (eid.length === 0 || qid.length === 0 || sid.length === 0) {
      this.statusMessage = teacherMissingIdMessage('考试评分');
      return;
    }
    this.isSubmitting = true;
    const path = TeacherLiveEndpoints.EXAM_GRADING_QUESTION_GRADE(eid, qid);
    const body: Record<string, Object> = { submission_id: sid, score: Number(this.score), feedback: this.feedback };
    this.statusMessage = teacherBackendActionMessage('POST', path);
    try {
      const resp = await this.apiClient.sendHttpRequest('POST', this.apiClient.buildUrl(path), this.apiClient.buildHeaders(), body);
      this.isSubmitting = false;
      this.statusMessage = resp !== null && resp.status === 200
        ? '评分已由后端接受。'
        : `评分请求失败（HTTP ${resp === null ? 'network' : resp.status}），未发布本地假成绩。`;
    } catch {
      this.isSubmitting = false;
      this.statusMessage = '评分请求失败，未发布本地假成绩。';
    }
  }

  private async publishGrades(): Promise<void> {
    const eid = this.examId.trim();
    if (eid.length === 0) {
      this.statusMessage = teacherMissingIdMessage('发布考试成绩');
      return;
    }
    const path = TeacherLiveEndpoints.EXAM_GRADING_PUBLISH(eid);
    this.statusMessage = teacherBackendActionMessage('POST', path);
    const resp = await this.apiClient.sendHttpRequest('POST', this.apiClient.buildUrl(path), this.apiClient.buildHeaders(), {});
    this.statusMessage = resp !== null && resp.status === 200
      ? '成绩发布请求已由后端接受。'
      : `成绩发布失败（HTTP ${resp === null ? 'network' : resp.status}），未显示假发布成功。`;
  }

  build(): void {
    Column() {
      Text('Exam Grading').fontSize(22).fontWeight(FontWeight.Bold).margin({ bottom: 12 });
      TextInput({ text: this.examId, placeholder: 'Exam ID' }).onChange((v: string) => { this.examId = v; }).width('100%').margin({ bottom: 8 });
      TextInput({ text: this.questionId, placeholder: 'Question ID' }).onChange((v: string) => { this.questionId = v; }).width('100%').margin({ bottom: 8 });
      Button('Load submissions from backend').width('100%').margin({ bottom: 8 }).onClick(() => { this.loadQuestionSubmissions(); });
      ForEach(this.gradingRows, (row: string) => {
        Text(row).fontSize(14).padding(10).width('100%').backgroundColor('#f6f8fb').margin({ bottom: 8 });
      });
      TextInput({ text: this.submissionId, placeholder: 'Submission ID' }).onChange((v: string) => { this.submissionId = v; }).width('100%').margin({ bottom: 8 });
      TextInput({ text: this.score, placeholder: 'Score' }).onChange((v: string) => { this.score = v; }).width('100%').margin({ bottom: 8 });
      TextInput({ text: this.feedback, placeholder: 'Feedback' }).onChange((v: string) => { this.feedback = v; }).width('100%').margin({ bottom: 8 });
      Button(this.isSubmitting ? 'Submitting…' : 'Submit backend grade').enabled(!this.isSubmitting).width('100%').onClick(() => { this.submitQuestionGrade(); });
      Button('Publish backend grades').width('100%').margin({ top: 8 }).onClick(() => { this.publishGrades(); });
      if (this.statusMessage.length > 0) {
        Text(this.statusMessage).fontSize(13).fontColor('#1976D2').margin({ top: 10 });
      }
    }.padding(16).width('100%').height('100%');
  }
}
