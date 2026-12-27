import cors from 'cors';
import express from 'express';

const uuidPattern =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;

class HttpError extends Error {
  constructor(status, message) {
    super(message);
    this.status = status;
  }
}

const asyncRoute = (handler) => (req, res, next) => {
  Promise.resolve(handler(req, res, next)).catch(next);
};

function requireUuid(value, label) {
  if (!uuidPattern.test(value)) {
    throw new HttpError(400, `${label} is invalid.`);
  }
}

function requireText(value, label, maxLength, allowEmpty = false) {
  if (
    typeof value !== 'string' ||
    (!allowEmpty && value.trim().length === 0) ||
    value.length > maxLength
  ) {
    throw new HttpError(400, `${label} is invalid.`);
  }
  return value.trim();
}

function courseJson(row, apiPublicUrl) {
  return {
    id: row.id,
    teacherId: row.teacher_id,
    teacherName: row.teacher_name,
    title: row.title,
    description: row.description,
    category: row.category,
    price: Number(row.price),
    isFree: Number(row.price) === 0,
    status: row.status,
    thumbnailUrl: row.thumbnail_data
      ? `${apiPublicUrl}/v1/courses/${row.id}/thumbnail`
      : null,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

function userJson(row) {
  return {
    uid: row.uid,
    name: row.name,
    email: row.email,
    role: row.role,
    photoUrl: row.photo_url,
    createdAt: row.created_at,
  };
}

function lessonJson(row) {
  return {
    id: row.id,
    courseId: row.course_id,
    title: row.title,
    description: row.description,
    order: row.lesson_order,
    videoUrl: row.video_url,
    resourceUrls: row.resource_urls,
    updatedAt: row.updated_at,
  };
}

async function userRole(db, uid) {
  const { rows } = await db.query('SELECT role FROM users WHERE uid = $1', [
    uid,
  ]);
  if (!rows[0]) throw new HttpError(403, 'A provisioned profile is required.');
  return rows[0].role;
}

async function requireRole(db, uid, roles) {
  if (!roles.includes(await userRole(db, uid))) {
    throw new HttpError(403, 'You do not have permission to do this.');
  }
}

async function canAccessCourse(db, uid, role, courseId) {
  if (role === 'admin') return true;
  const { rows } = await db.query(
    `SELECT c.teacher_id, c.status,
            EXISTS (
              SELECT 1 FROM enrollments e
              WHERE e.course_id = c.id
                AND e.student_id = $2
                AND e.status = 'active'
            ) AS enrolled
       FROM courses c WHERE c.id = $1`,
    [courseId, uid],
  );
  const course = rows[0];
  return Boolean(
    course &&
      (course.status === 'published' ||
        (role === 'teacher' && course.teacher_id === uid) ||
        course.enrolled),
  );
}

function validateCourse(input) {
  const price = Number(input.price);
  if (!Number.isFinite(price) || price < 0 || price > 1000000) {
    throw new HttpError(400, 'Course price is invalid.');
  }
  return {
    title: requireText(input.title, 'Course title', 120),
    description: requireText(input.description, 'Course description', 4000),
    category: requireText(input.category, 'Course category', 60),
    price,
  };
}

export function createApp({
  db,
  verifyIdToken,
  apiPublicUrl = process.env.API_PUBLIC_URL ?? 'http://localhost:8080',
  allowedOrigins = process.env.CORS_ORIGINS?.split(',') ?? ['http://localhost:3000'],
}) {
  const app = express();
  app.disable('x-powered-by');
  app.use(
    cors({
      origin(origin, callback) {
        if (
          !origin ||
          allowedOrigins.includes('*') ||
          allowedOrigins.includes(origin) ||
          /^https?:\/\/(localhost|127\.0\.0\.1)(:\d+)?$/.test(origin)
        ) {
          callback(null, true);
          return;
        }
        callback(new HttpError(403, 'This origin is not allowed.'));
      },
    }),
  );
  app.use(express.json({ limit: '1mb' }));

  const authenticate = asyncRoute(async (req, _res, next) => {
    const [scheme, token] = (req.get('authorization') ?? '').split(' ');
    if (scheme !== 'Bearer' || !token) {
      throw new HttpError(401, 'Sign in to continue.');
    }
    try {
      req.user = await verifyIdToken(token);
      if (!req.user.uid || !req.user.email) {
        throw new HttpError(401, 'The sign-in token is invalid.');
      }
    } catch (error) {
      if (error instanceof HttpError) throw error;
      throw new HttpError(401, 'The sign-in token is invalid or expired.');
    }
    next();
  });

  app.get('/healthz', asyncRoute(async (_req, res) => {
    await db.query('SELECT 1');
    res.json({ status: 'ok' });
  }));

  app.get('/v1/me', authenticate, asyncRoute(async (req, res) => {
    const { rows } = await db.query('SELECT * FROM users WHERE uid = $1', [
      req.user.uid,
    ]);
    if (!rows[0]) throw new HttpError(404, 'Profile not found.');
    res.json(userJson(rows[0]));
  }));

  app.post('/v1/me', authenticate, asyncRoute(async (req, res) => {
    const name = requireText(req.body.name, 'Name', 100);
    const email = req.user.email.trim().toLowerCase();
    const { rows } = await db.query(
      `INSERT INTO users (uid, email, name, role)
       VALUES ($1, $2, $3, 'student')
       ON CONFLICT (uid) DO NOTHING
       RETURNING *`,
      [req.user.uid, email, name],
    );
    if (rows[0]) return res.status(201).json(userJson(rows[0]));
    const existing = await db.query('SELECT * FROM users WHERE uid = $1', [
      req.user.uid,
    ]);
    if (!existing.rows[0]) {
      throw new HttpError(409, 'This email is already linked to another user.');
    }
    res.json(userJson(existing.rows[0]));
  }));

  app.patch('/v1/me', authenticate, asyncRoute(async (req, res) => {
    const name = requireText(req.body.name, 'Name', 100);
    const photoUrl =
      req.body.photoUrl == null || req.body.photoUrl === ''
        ? null
        : requireText(req.body.photoUrl, 'Photo URL', 2048);
    if (photoUrl && !photoUrl.startsWith('https://')) {
      throw new HttpError(400, 'Photo URL must use HTTPS.');
    }
    const { rows } = await db.query(
      `UPDATE users SET name = $2, photo_url = $3
       WHERE uid = $1 RETURNING *`,
      [req.user.uid, name, photoUrl],
    );
    if (!rows[0]) throw new HttpError(404, 'Profile not found.');
    res.json(userJson(rows[0]));
  }));

  app.get('/v1/courses', authenticate, asyncRoute(async (req, res) => {
    const role = await userRole(db, req.user.uid);
    let rows;
    if (req.query.scope === 'mine' && role === 'teacher') {
      ({ rows } = await db.query(
        'SELECT * FROM courses WHERE teacher_id = $1 ORDER BY title LIMIT 100',
        [req.user.uid],
      ));
    } else {
      ({ rows } = await db.query(
        `SELECT * FROM courses
         WHERE status = 'published'
         ORDER BY title LIMIT 100`,
      ));
    }
    res.json(rows.map((row) => courseJson(row, apiPublicUrl)));
  }));

  app.post('/v1/courses', authenticate, asyncRoute(async (req, res) => {
    await requireRole(db, req.user.uid, ['teacher']);
    const course = validateCourse(req.body);
    const profile = await db.query('SELECT name FROM users WHERE uid = $1', [
      req.user.uid,
    ]);
    const { rows } = await db.query(
      `INSERT INTO courses
         (teacher_id, teacher_name, title, description, category, price)
       VALUES ($1, $2, $3, $4, $5, $6)
       RETURNING *`,
      [
        req.user.uid,
        profile.rows[0].name,
        course.title,
        course.description,
        course.category,
        course.price,
      ],
    );
    res.status(201).json(courseJson(rows[0], apiPublicUrl));
  }));

  app.get('/v1/courses/:courseId', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    const role = await userRole(db, req.user.uid);
    const { rows } = await db.query('SELECT * FROM courses WHERE id = $1', [
      req.params.courseId,
    ]);
    if (!rows[0] || !(await canAccessCourse(db, req.user.uid, role, req.params.courseId))) {
      throw new HttpError(404, 'Course not found.');
    }
    res.json(courseJson(rows[0], apiPublicUrl));
  }));

  app.patch('/v1/courses/:courseId', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const course = validateCourse(req.body);
    const { rows } = await db.query(
      `UPDATE courses SET title = $3, description = $4, category = $5,
              price = $6, teacher_name = (SELECT name FROM users WHERE uid = $2),
              updated_at = now()
       WHERE id = $1 AND teacher_id = $2 RETURNING *`,
      [
        req.params.courseId,
        req.user.uid,
        course.title,
        course.description,
        course.category,
        course.price,
      ],
    );
    if (!rows[0]) throw new HttpError(404, 'Course not found.');
    res.json(courseJson(rows[0], apiPublicUrl));
  }));

  app.patch('/v1/courses/:courseId/status', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const status = req.body.status;
    if (!['draft', 'published', 'unpublished'].includes(status)) {
      throw new HttpError(400, 'Course status is invalid.');
    }
    const { rows } = await db.query(
      `UPDATE courses SET status = $3, updated_at = now()
       WHERE id = $1 AND teacher_id = $2 RETURNING *`,
      [req.params.courseId, req.user.uid, status],
    );
    if (!rows[0]) throw new HttpError(404, 'Course not found.');
    res.json(courseJson(rows[0], apiPublicUrl));
  }));

  app.get('/v1/courses/:courseId/lessons', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    const role = await userRole(db, req.user.uid);
    if (!(await canAccessCourse(db, req.user.uid, role, req.params.courseId))) {
      throw new HttpError(404, 'Course not found.');
    }
    const { rows } = await db.query(
      `SELECT l.* FROM lessons l JOIN courses c ON c.id = l.course_id
       WHERE l.course_id = $1
         AND (c.teacher_id = $2 OR EXISTS (
           SELECT 1 FROM enrollments e
           WHERE e.course_id = c.id AND e.student_id = $2 AND e.status = 'active'
         ))
       ORDER BY l.lesson_order`,
      [req.params.courseId, req.user.uid],
    );
    res.json(rows.map(lessonJson));
  }));

  app.post('/v1/courses/:courseId/lessons', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const { rows: courseRows } = await db.query(
      'SELECT id FROM courses WHERE id = $1 AND teacher_id = $2',
      [req.params.courseId, req.user.uid],
    );
    if (!courseRows[0]) throw new HttpError(404, 'Course not found.');
    const lesson = validateLesson(req.body);
    const { rows } = await db.query(
      `INSERT INTO lessons
         (course_id, title, description, lesson_order, video_url, resource_urls)
       VALUES ($1, $2, $3, $4, $5, $6) RETURNING *`,
      [
        req.params.courseId,
        lesson.title,
        lesson.description,
        lesson.order,
        lesson.videoUrl,
        lesson.resourceUrls,
      ],
    );
    res.status(201).json(lessonJson(rows[0]));
  }));

  app.patch('/v1/courses/:courseId/lessons/:lessonId', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    requireUuid(req.params.lessonId, 'Lesson ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const lesson = validateLesson(req.body);
    const { rows } = await db.query(
      `UPDATE lessons l SET title = $3, description = $4, lesson_order = $5,
              video_url = $6, resource_urls = $7, updated_at = now()
       FROM courses c
       WHERE l.id = $1 AND l.course_id = $2 AND c.id = l.course_id
         AND c.teacher_id = $8 RETURNING l.*`,
      [
        req.params.lessonId,
        req.params.courseId,
        lesson.title,
        lesson.description,
        lesson.order,
        lesson.videoUrl,
        lesson.resourceUrls,
        req.user.uid,
      ],
    );
    if (!rows[0]) throw new HttpError(404, 'Lesson not found.');
    res.json(lessonJson(rows[0]));
  }));

  app.delete('/v1/courses/:courseId/lessons/:lessonId', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    requireUuid(req.params.lessonId, 'Lesson ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const { rowCount } = await db.query(
      `DELETE FROM lessons l USING courses c
       WHERE l.id = $1 AND l.course_id = $2 AND c.id = l.course_id
         AND c.teacher_id = $3`,
      [req.params.lessonId, req.params.courseId, req.user.uid],
    );
    if (!rowCount) throw new HttpError(404, 'Lesson not found.');
    res.status(204).end();
  }));

  app.post('/v1/courses/:courseId/lessons/reorder', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    await requireRole(db, req.user.uid, ['teacher']);
    if (
      !Array.isArray(req.body.lessonIds) ||
      req.body.lessonIds.some((id) => typeof id !== 'string' || !uuidPattern.test(id)) ||
      new Set(req.body.lessonIds).size !== req.body.lessonIds.length ||
      req.body.lessonIds.length > 500
    ) {
      throw new HttpError(400, 'Lesson order is invalid.');
    }
    const client = await db.connect();
    try {
      await client.query('BEGIN');
      const { rows } = await client.query(
        `SELECT l.id FROM lessons l JOIN courses c ON c.id = l.course_id
         WHERE l.course_id = $1 AND c.teacher_id = $2 FOR UPDATE`,
        [req.params.courseId, req.user.uid],
      );
      const currentIds = new Set(rows.map((row) => row.id));
      if (
        rows.length !== req.body.lessonIds.length ||
        req.body.lessonIds.some((id) => !currentIds.has(id))
      ) {
        throw new HttpError(400, 'Lesson order does not match this course.');
      }
      for (let index = 0; index < req.body.lessonIds.length; index++) {
        await client.query(
          'UPDATE lessons SET lesson_order = $3 WHERE course_id = $1 AND id = $2',
          [req.params.courseId, req.body.lessonIds[index], 1000 + index],
        );
      }
      for (let index = 0; index < req.body.lessonIds.length; index++) {
        await client.query(
          `UPDATE lessons SET lesson_order = $3, updated_at = now()
           WHERE course_id = $1 AND id = $2`,
          [req.params.courseId, req.body.lessonIds[index], index],
        );
      }
      await client.query('COMMIT');
      res.status(204).end();
    } catch (error) {
      await client.query('ROLLBACK');
      throw error;
    } finally {
      client.release();
    }
  }));

  app.post('/v1/courses/:courseId/enrollment', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    await requireRole(db, req.user.uid, ['student']);
    const { rows } = await db.query(
      `INSERT INTO enrollments (student_id, course_id)
       SELECT $1, id FROM courses
       WHERE id = $2 AND status = 'published' AND price = 0
       ON CONFLICT (student_id, course_id) DO NOTHING
       RETURNING *`,
      [req.user.uid, req.params.courseId],
    );
    if (rows[0]) return res.status(201).json(enrollmentJson(rows[0]));
    const existing = await db.query(
      `SELECT * FROM enrollments WHERE student_id = $1 AND course_id = $2`,
      [req.user.uid, req.params.courseId],
    );
    if (existing.rows[0]) return res.json(enrollmentJson(existing.rows[0]));
    throw new HttpError(409, 'Only published free courses can be enrolled in.');
  }));

  app.get('/v1/me/enrollments', authenticate, asyncRoute(async (req, res) => {
    const { rows } = await db.query(
      `SELECT e.*, c.title AS course_title
       FROM enrollments e JOIN courses c ON c.id = e.course_id
       WHERE e.student_id = $1 ORDER BY e.enrolled_at DESC LIMIT 100`,
      [req.user.uid],
    );
    res.json(rows.map(enrollmentJson));
  }));

  app.get('/v1/courses/:courseId/enrollment', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    const { rows } = await db.query(
      `SELECT * FROM enrollments WHERE student_id = $1 AND course_id = $2`,
      [req.user.uid, req.params.courseId],
    );
    res.json(rows[0] ? enrollmentJson(rows[0]) : null);
  }));

  app.get('/v1/courses/:courseId/progress', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    const role = await userRole(db, req.user.uid);
    if (role !== 'admin') {
      const { rows } = await db.query(
        `SELECT 1 FROM enrollments WHERE student_id = $1
         AND course_id = $2 AND status = 'active'`,
        [req.user.uid, req.params.courseId],
      );
      if (!rows[0]) throw new HttpError(403, 'An active enrollment is required.');
    }
    const { rows } = await db.query(
      `SELECT student_id, course_id, lesson_id, completed, completed_at
       FROM lesson_progress WHERE student_id = $1 AND course_id = $2`,
      [req.user.uid, req.params.courseId],
    );
    res.json(rows.map(progressJson));
  }));

  app.put('/v1/courses/:courseId/progress/:lessonId', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    requireUuid(req.params.lessonId, 'Lesson ID');
    await requireRole(db, req.user.uid, ['student']);
    if (typeof req.body.completed !== 'boolean') {
      throw new HttpError(400, 'Completion state is invalid.');
    }
    const { rows } = await db.query(
      `INSERT INTO lesson_progress (student_id, course_id, lesson_id, completed, completed_at)
       SELECT $1, l.course_id, l.id, $4, CASE WHEN $4 THEN now() END
       FROM lessons l JOIN enrollments e ON e.course_id = l.course_id
       WHERE l.id = $3 AND l.course_id = $2
         AND e.student_id = $1 AND e.status = 'active'
       ON CONFLICT (student_id, course_id, lesson_id)
       DO UPDATE SET completed = EXCLUDED.completed,
                     completed_at = EXCLUDED.completed_at
       RETURNING *`,
      [
        req.user.uid,
        req.params.courseId,
        req.params.lessonId,
        req.body.completed,
      ],
    );
    if (!rows[0]) throw new HttpError(403, 'An active enrollment is required.');
    res.json(progressJson(rows[0]));
  }));

  app.get('/v1/courses/:courseId/exams', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    const role = await userRole(db, req.user.uid);
    if (!(await canAccessCourse(db, req.user.uid, role, req.params.courseId))) {
      throw new HttpError(404, 'Course not found.');
    }
    const { rows } = await db.query(
      `SELECT id, course_id, title, duration_minutes, passing_score
       FROM exams WHERE course_id = $1 ORDER BY created_at`,
      [req.params.courseId],
    );
    res.json(rows.map(examJson));
  }));

  app.post('/v1/courses/:courseId/exams', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const { rows: courseRows } = await db.query(
      'SELECT id FROM courses WHERE id = $1 AND teacher_id = $2',
      [req.params.courseId, req.user.uid],
    );
    if (!courseRows[0]) throw new HttpError(404, 'Course not found.');
    const exam = validateExam(req.body);
    const { rows } = await db.query(
      `INSERT INTO exams (course_id, title, duration_minutes, passing_score)
       VALUES ($1, $2, $3, $4) RETURNING *`,
      [
        req.params.courseId,
        exam.title,
        exam.durationMinutes,
        exam.passingScore,
      ],
    );
    res.status(201).json(examJson(rows[0]));
  }));

  app.patch('/v1/exams/:examId', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.examId, 'Exam ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const exam = validateExam(req.body);
    const { rows } = await db.query(
      `UPDATE exams e SET title = $2, duration_minutes = $3, passing_score = $4
       FROM courses c
       WHERE e.id = $1 AND c.id = e.course_id AND c.teacher_id = $5
       RETURNING e.*`,
      [
        req.params.examId,
        exam.title,
        exam.durationMinutes,
        exam.passingScore,
        req.user.uid,
      ],
    );
    if (!rows[0]) throw new HttpError(404, 'Exam not found.');
    res.json(examJson(rows[0]));
  }));

  app.delete('/v1/exams/:examId', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.examId, 'Exam ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const { rowCount } = await db.query(
      `DELETE FROM exams e USING courses c
       WHERE e.id = $1 AND c.id = e.course_id AND c.teacher_id = $2`,
      [req.params.examId, req.user.uid],
    );
    if (!rowCount) throw new HttpError(404, 'Exam not found.');
    res.status(204).end();
  }));

  app.get('/v1/exams/:examId/questions', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.examId, 'Exam ID');
    const role = await userRole(db, req.user.uid);
    const { rows: examRows } = await db.query(
      `SELECT e.id, e.course_id, c.teacher_id FROM exams e
       JOIN courses c ON c.id = e.course_id WHERE e.id = $1`,
      [req.params.examId],
    );
    const exam = examRows[0];
    if (
      !exam ||
      !(role === 'admin' ||
        (role === 'teacher' && exam.teacher_id === req.user.uid) ||
        (role === 'student' &&
          (await hasActiveEnrollment(db, req.user.uid, exam.course_id))))
    ) {
      throw new HttpError(404, 'Exam not found.');
    }
    const includeAnswers =
      role === 'admin' ||
      (role === 'teacher' && exam.teacher_id === req.user.uid);
    const fields = includeAnswers
      ? 'id, question, options, correct_index, question_order'
      : 'id, question, options, question_order';
    const { rows } = await db.query(
      `SELECT ${fields} FROM exam_questions
       WHERE exam_id = $1 ORDER BY question_order, id`,
      [req.params.examId],
    );
    res.json(rows.map(questionJson));
  }));

  app.post('/v1/exams/:examId/questions', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.examId, 'Exam ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const { rows: examRows } = await db.query(
      `SELECT e.id FROM exams e JOIN courses c ON c.id = e.course_id
       WHERE e.id = $1 AND c.teacher_id = $2`,
      [req.params.examId, req.user.uid],
    );
    if (!examRows[0]) throw new HttpError(404, 'Exam not found.');
    const question = validateQuestion(req.body);
    const { rows } = await db.query(
      `INSERT INTO exam_questions
         (exam_id, question, options, correct_index, question_order)
       VALUES ($1, $2, $3, $4, $5) RETURNING *`,
      [
        req.params.examId,
        question.question,
        question.options,
        question.correctIndex,
        question.order,
      ],
    );
    res.status(201).json(questionJson(rows[0]));
  }));

  app.patch('/v1/exams/:examId/questions/:questionId', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.examId, 'Exam ID');
    requireUuid(req.params.questionId, 'Question ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const question = validateQuestion(req.body);
    const { rows } = await db.query(
      `UPDATE exam_questions q
       SET question = $3, options = $4, correct_index = $5, question_order = $6
       FROM exams e JOIN courses c ON c.id = e.course_id
       WHERE q.id = $1 AND q.exam_id = $2 AND e.id = q.exam_id
         AND c.teacher_id = $7 RETURNING q.*`,
      [
        req.params.questionId,
        req.params.examId,
        question.question,
        question.options,
        question.correctIndex,
        question.order,
        req.user.uid,
      ],
    );
    if (!rows[0]) throw new HttpError(404, 'Question not found.');
    res.json(questionJson(rows[0]));
  }));

  app.delete('/v1/exams/:examId/questions/:questionId', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.examId, 'Exam ID');
    requireUuid(req.params.questionId, 'Question ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const { rowCount } = await db.query(
      `DELETE FROM exam_questions q
       USING exams e, courses c
       WHERE q.id = $1 AND q.exam_id = $2 AND e.id = q.exam_id
         AND c.id = e.course_id AND c.teacher_id = $3`,
      [req.params.questionId, req.params.examId, req.user.uid],
    );
    if (!rowCount) throw new HttpError(404, 'Question not found.');
    res.status(204).end();
  }));

  app.post('/v1/exams/:examId/attempts', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.examId, 'Exam ID');
    await requireRole(db, req.user.uid, ['student']);
    const { rows: examRows } = await db.query(
      'SELECT id, course_id, passing_score FROM exams WHERE id = $1',
      [req.params.examId],
    );
    const exam = examRows[0];
    if (
      !exam ||
      !(await hasActiveEnrollment(db, req.user.uid, exam.course_id))
    ) {
      throw new HttpError(404, 'Exam not found.');
    }
    const answers = req.body.answers;
    if (!answers || typeof answers !== 'object' || Array.isArray(answers)) {
      throw new HttpError(400, 'Exam answers are invalid.');
    }
    const { rows: questions } = await db.query(
      `SELECT id, correct_index, options
       FROM exam_questions WHERE exam_id = $1`,
      [req.params.examId],
    );
    if (questions.length === 0 || Object.keys(answers).length !== questions.length) {
      throw new HttpError(400, 'Answer every exam question before submitting.');
    }
    let correct = 0;
    for (const question of questions) {
      const selected = answers[question.id];
      if (
        !Number.isInteger(selected) ||
        selected < 0 ||
        selected >= question.options.length
      ) {
        throw new HttpError(400, 'One or more answers are invalid.');
      }
      if (selected === question.correct_index) correct++;
    }
    const score = Math.round((correct / questions.length) * 100);
    const { rows } = await db.query(
      `INSERT INTO exam_attempts (student_id, exam_id, score, answers)
       VALUES ($1, $2, $3, $4) RETURNING score, submitted_at`,
      [req.user.uid, req.params.examId, score, JSON.stringify(answers)],
    );
    res.status(201).json({
      score: rows[0].score,
      passed: rows[0].score >= exam.passing_score,
      submittedAt: rows[0].submitted_at,
    });
  }));

  app.get('/v1/me/notifications', authenticate, asyncRoute(async (req, res) => {
    const { rows } = await db.query(
      `SELECT id, recipient_id, title, body, is_read, created_at
       FROM notifications WHERE recipient_id = $1
       ORDER BY created_at DESC LIMIT 100`,
      [req.user.uid],
    );
    res.json(rows.map(notificationJson));
  }));

  app.patch('/v1/me/notifications/:notificationId', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.notificationId, 'Notification ID');
    if (typeof req.body.read !== 'boolean') {
      throw new HttpError(400, 'Read state is invalid.');
    }
    const { rows } = await db.query(
      `UPDATE notifications SET is_read = $3
       WHERE id = $1 AND recipient_id = $2 RETURNING id`,
      [req.params.notificationId, req.user.uid, req.body.read],
    );
    if (!rows[0]) throw new HttpError(404, 'Notification not found.');
    res.status(204).end();
  }));

  app.post('/v1/me/notifications/read-all', authenticate, asyncRoute(async (req, res) => {
    await db.query(
      'UPDATE notifications SET is_read = true WHERE recipient_id = $1',
      [req.user.uid],
    );
    res.status(204).end();
  }));

  app.get('/v1/live-streams', authenticate, asyncRoute(async (req, res) => {
    const role = await userRole(db, req.user.uid);
    const { rows } =
      role === 'teacher'
        ? await db.query(
            `SELECT * FROM live_streams WHERE teacher_id = $1
             ORDER BY updated_at DESC LIMIT 100`,
            [req.user.uid],
          )
        : await db.query(
            `SELECT * FROM live_streams WHERE is_live = true
             ORDER BY updated_at DESC LIMIT 100`,
          );
    res.json(rows.map(liveStreamJson));
  }));

  app.post('/v1/live-streams', authenticate, asyncRoute(async (req, res) => {
    await requireRole(db, req.user.uid, ['teacher']);
    const stream = validateLiveStream(req.body);
    const { rows } = await db.query(
      `INSERT INTO live_streams (teacher_id, title, youtube_url, is_live)
       VALUES ($1, $2, $3, $4) RETURNING *`,
      [req.user.uid, stream.title, stream.youtubeUrl, stream.isLive],
    );
    res.status(201).json(liveStreamJson(rows[0]));
  }));

  app.patch('/v1/live-streams/:streamId', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.streamId, 'Stream ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const stream = validateLiveStream(req.body);
    const { rows } = await db.query(
      `UPDATE live_streams SET title = $3, youtube_url = $4, is_live = $5,
              updated_at = now()
       WHERE id = $1 AND teacher_id = $2 RETURNING *`,
      [
        req.params.streamId,
        req.user.uid,
        stream.title,
        stream.youtubeUrl,
        stream.isLive,
      ],
    );
    if (!rows[0]) throw new HttpError(404, 'Live stream not found.');
    res.json(liveStreamJson(rows[0]));
  }));

  app.delete('/v1/live-streams/:streamId', authenticate, asyncRoute(async (req, res) => {
    requireUuid(req.params.streamId, 'Stream ID');
    await requireRole(db, req.user.uid, ['teacher']);
    const { rowCount } = await db.query(
      'DELETE FROM live_streams WHERE id = $1 AND teacher_id = $2',
      [req.params.streamId, req.user.uid],
    );
    if (!rowCount) throw new HttpError(404, 'Live stream not found.');
    res.status(204).end();
  }));

  app.post(
    '/v1/courses/:courseId/thumbnail',
    authenticate,
    express.raw({ type: 'image/*', limit: '5mb' }),
    asyncRoute(async (req, res) => {
      requireUuid(req.params.courseId, 'Course ID');
      await requireRole(db, req.user.uid, ['teacher']);
      if (!Buffer.isBuffer(req.body) || req.body.length === 0) {
        throw new HttpError(400, 'Select an image to upload.');
      }
      const contentType = req.get('content-type');
      const { rows } = await db.query(
        `UPDATE courses SET thumbnail_content_type = $3,
                thumbnail_data = $4, updated_at = now()
         WHERE id = $1 AND teacher_id = $2 RETURNING id`,
        [req.params.courseId, req.user.uid, contentType, req.body],
      );
      if (!rows[0]) throw new HttpError(404, 'Course not found.');
      res.status(204).end();
    }),
  );

  app.get('/v1/courses/:courseId/thumbnail', asyncRoute(async (req, res) => {
    requireUuid(req.params.courseId, 'Course ID');
    const { rows } = await db.query(
      `SELECT c.status, c.teacher_id, c.thumbnail_content_type, c.thumbnail_data
       FROM courses c WHERE c.id = $1`,
      [req.params.courseId],
    );
    const course = rows[0];
    if (
      !course ||
      !course.thumbnail_data ||
      course.status !== 'published'
    ) {
      throw new HttpError(404, 'Image not found.');
    }
    res
      .set('Content-Type', course.thumbnail_content_type)
      .set('Cache-Control', 'public, max-age=3600')
      .send(course.thumbnail_data);
  }));

  app.get('/v1/admin/metrics', authenticate, asyncRoute(async (req, res) => {
    await requireRole(db, req.user.uid, ['admin']);
    const { rows } = await db.query(
      `SELECT
        (SELECT count(*)::int FROM users) AS users,
        (SELECT count(*)::int FROM courses) AS courses,
        (SELECT count(*)::int FROM enrollments) AS enrollments,
        (SELECT count(*)::int FROM exams) AS exams`,
    );
    res.json(rows[0]);
  }));

  app.use((error, _req, res, _next) => {
    if (error instanceof HttpError) {
      return res.status(error.status).json({ error: error.message });
    }
    if (error.code === '23505') {
      return res.status(409).json({ error: 'That record already exists.' });
    }
    console.error(error);
    res.status(500).json({ error: 'The request could not be completed.' });
  });

  app.use((_req, res) => {
    res.status(404).json({ error: 'Route not found.' });
  });

  return app;
}

function validateLesson(input) {
  if (
    !Number.isInteger(input.order) ||
    input.order < 0 ||
    input.order > 500 ||
    !Array.isArray(input.resourceUrls) ||
    input.resourceUrls.length > 10 ||
    input.resourceUrls.some((url) => typeof url !== 'string')
  ) {
    throw new HttpError(400, 'Lesson details are invalid.');
  }
  return {
    title: requireText(input.title, 'Lesson title', 120),
    description: requireText(input.description ?? '', 'Lesson description', 2000, true),
    order: input.order,
    videoUrl:
      input.videoUrl == null || input.videoUrl === ''
        ? null
        : requireText(input.videoUrl, 'Video URL', 2048),
    resourceUrls: input.resourceUrls.map((url) =>
      requireText(url, 'Resource URL', 2048),
    ),
  };
}

function validateExam(input) {
  const durationMinutes = Number(input.durationMinutes);
  const passingScore = Number(input.passingScore);
  if (
    !Number.isInteger(durationMinutes) ||
    durationMinutes < 1 ||
    durationMinutes > 300 ||
    !Number.isInteger(passingScore) ||
    passingScore < 1 ||
    passingScore > 100
  ) {
    throw new HttpError(400, 'Exam settings are invalid.');
  }
  return {
    title: requireText(input.title, 'Exam title', 120),
    durationMinutes,
    passingScore,
  };
}

function validateQuestion(input) {
  if (
    !Array.isArray(input.options) ||
    input.options.length < 2 ||
    input.options.length > 10 ||
    input.options.some((option) => typeof option !== 'string') ||
    !Number.isInteger(input.correctIndex) ||
    input.correctIndex < 0 ||
    input.correctIndex >= input.options.length
  ) {
    throw new HttpError(400, 'Question details are invalid.');
  }
  return {
    question: requireText(input.question, 'Question', 2000),
    options: input.options.map((option) => requireText(option, 'Option', 500)),
    correctIndex: input.correctIndex,
    order: Number.isInteger(input.order) ? input.order : 0,
  };
}

function validateLiveStream(input) {
  const title = requireText(input.title, 'Stream title', 120);
  const youtubeUrl = requireText(input.youtubeUrl, 'YouTube URL', 2048);
  let url;
  try {
    url = new URL(youtubeUrl);
  } catch {
    throw new HttpError(400, 'YouTube URL is invalid.');
  }
  if (
    url.protocol !== 'https:' ||
    !['youtube.com', 'www.youtube.com', 'youtu.be', 'www.youtube.com'].includes(
      url.hostname,
    )
  ) {
    throw new HttpError(400, 'Use a valid HTTPS YouTube URL.');
  }
  if (typeof input.isLive !== 'boolean') {
    throw new HttpError(400, 'Live status is invalid.');
  }
  return { title, youtubeUrl, isLive: input.isLive };
}

async function hasActiveEnrollment(db, uid, courseId) {
  const { rows } = await db.query(
    `SELECT 1 FROM enrollments
     WHERE student_id = $1 AND course_id = $2 AND status = 'active'`,
    [uid, courseId],
  );
  return Boolean(rows[0]);
}

function examJson(row) {
  return {
    id: row.id,
    courseId: row.course_id,
    title: row.title,
    durationMinutes: row.duration_minutes,
    passingScore: row.passing_score,
  };
}

function questionJson(row) {
  return {
    id: row.id,
    question: row.question,
    options: row.options,
    ...(row.correct_index == null ? {} : { correctIndex: row.correct_index }),
  };
}

function notificationJson(row) {
  return {
    id: row.id,
    recipientId: row.recipient_id,
    title: row.title,
    body: row.body,
    read: row.is_read,
    createdAt: row.created_at,
  };
}

function liveStreamJson(row) {
  return {
    id: row.id,
    teacherId: row.teacher_id,
    title: row.title,
    youtubeUrl: row.youtube_url,
    isLive: row.is_live,
    createdAt: row.created_at,
    updatedAt: row.updated_at,
  };
}

function enrollmentJson(row) {
  return {
    id: row.id,
    studentId: row.student_id,
    courseId: row.course_id,
    courseTitle: row.course_title ?? null,
    status: row.status,
    enrolledAt: row.enrolled_at,
  };
}

function progressJson(row) {
  return {
    id: `${row.student_id}_${row.course_id}_${row.lesson_id}`,
    studentId: row.student_id,
    courseId: row.course_id,
    lessonId: row.lesson_id,
    completed: row.completed,
    completedAt: row.completed_at,
  };
}
