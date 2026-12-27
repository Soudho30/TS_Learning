import { randomUUID } from 'node:crypto';
import { beforeEach, test } from 'node:test';
import assert from 'node:assert/strict';

import { newDb } from 'pg-mem';
import request from 'supertest';

import { createApp } from '../src/app.mjs';

const ids = {
  student: 'student-uid',
  teacher: 'teacher-uid',
  course: '00000000-0000-4000-8000-000000000001',
  exam: '00000000-0000-4000-8000-000000000002',
  question: '00000000-0000-4000-8000-000000000003',
};

let app;
let pool;

beforeEach(async () => {
  const memoryDb = newDb();
  memoryDb.public.registerFunction({
    name: 'gen_random_uuid',
    returns: 'uuid',
    implementation: randomUUID,
  });
  const Pool = memoryDb.adapters.createPg().Pool;
  pool = new Pool();
  await pool.query(`
    CREATE TABLE users (
      uid TEXT PRIMARY KEY, email TEXT UNIQUE NOT NULL, name TEXT NOT NULL,
      role TEXT NOT NULL, photo_url TEXT,
      created_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );
    CREATE TABLE courses (
      id UUID PRIMARY KEY, teacher_id TEXT NOT NULL, teacher_name TEXT NOT NULL,
      title TEXT NOT NULL, description TEXT NOT NULL, category TEXT NOT NULL,
      price NUMERIC NOT NULL, status TEXT NOT NULL,
      thumbnail_content_type TEXT, thumbnail_data BYTEA,
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );
    CREATE TABLE enrollments (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(), student_id TEXT NOT NULL,
      course_id UUID NOT NULL, status TEXT NOT NULL DEFAULT 'active',
      enrolled_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      UNIQUE (student_id, course_id)
    );
    CREATE TABLE exams (
      id UUID PRIMARY KEY, course_id UUID NOT NULL, title TEXT NOT NULL,
      duration_minutes INT NOT NULL, passing_score INT NOT NULL
    );
    CREATE TABLE exam_questions (
      id UUID PRIMARY KEY, exam_id UUID NOT NULL, question TEXT NOT NULL,
      options TEXT[] NOT NULL, correct_index INT NOT NULL, question_order INT
    );
    CREATE TABLE exam_attempts (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(), student_id TEXT NOT NULL,
      exam_id UUID NOT NULL, score INT NOT NULL, answers JSONB NOT NULL,
      submitted_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      UNIQUE (student_id, exam_id)
    );
    CREATE TABLE live_streams (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(), teacher_id TEXT NOT NULL,
      title TEXT NOT NULL, youtube_url TEXT NOT NULL, is_live BOOLEAN NOT NULL,
      created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
      updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );
    CREATE TABLE notifications (
      id UUID PRIMARY KEY DEFAULT gen_random_uuid(), recipient_id TEXT NOT NULL,
      title TEXT NOT NULL, body TEXT NOT NULL, is_read BOOLEAN NOT NULL DEFAULT false,
      created_at TIMESTAMPTZ NOT NULL DEFAULT now()
    );
  `);
  await pool.query(
    `INSERT INTO users (uid, email, name, role) VALUES
      ($1, 'student@example.com', 'Student', 'student'),
      ($2, 'teacher@example.com', 'Teacher', 'teacher')`,
    [ids.student, ids.teacher],
  );
  await pool.query(
    `INSERT INTO courses
       (id, teacher_id, teacher_name, title, description, category, price, status)
     VALUES ($1, $2, 'Teacher', 'Course', 'Description', 'Science', 0, 'published')`,
    [ids.course, ids.teacher],
  );
  await pool.query(
    `INSERT INTO enrollments (student_id, course_id)
     VALUES ($1, $2)`,
    [ids.student, ids.course],
  );
  await pool.query(
    `INSERT INTO exams (id, course_id, title, duration_minutes, passing_score)
     VALUES ($1, $2, 'Quiz', 20, 70)`,
    [ids.exam, ids.course],
  );
  await pool.query(
    `INSERT INTO exam_questions
       (id, exam_id, question, options, correct_index, question_order)
     VALUES ($1, $2, 'Which option is right?', ARRAY['A', 'B'], 1, 0)`,
    [ids.question, ids.exam],
  );

  const tokens = {
    student: { uid: ids.student, email: 'student@example.com' },
    teacher: { uid: ids.teacher, email: 'teacher@example.com' },
    'new-student': { uid: 'new-student-uid', email: 'new@example.com' },
  };
  app = createApp({
    db: pool,
    verifyIdToken: async (token) => {
      if (!tokens[token]) throw new Error('invalid token');
      return tokens[token];
    },
    apiPublicUrl: 'http://localhost:8080',
  });
});

test('rejects protected API requests without a Firebase token', async () => {
  await request(app).get('/v1/me').expect(401);
});

test('new profiles are always student profiles', async () => {
  const response = await request(app)
    .post('/v1/me')
    .set('Authorization', 'Bearer new-student')
    .send({ name: 'New Student', role: 'admin' })
    .expect(201);
  assert.equal(response.body.role, 'student');
});

test('students cannot read exam answer keys', async () => {
  const response = await request(app)
    .get(`/v1/exams/${ids.exam}/questions`)
    .set('Authorization', 'Bearer student')
    .expect(200);
  assert.equal(response.body[0].question, 'Which option is right?');
  assert.equal('correctIndex' in response.body[0], false);
});

test('exam scores are calculated server-side from submitted answers', async () => {
  const response = await request(app)
    .post(`/v1/exams/${ids.exam}/attempts`)
    .set('Authorization', 'Bearer student')
    .send({ answers: { [ids.question]: 1 }, score: 0 })
    .expect(201);
  assert.equal(response.body.score, 100);
  assert.equal(response.body.passed, true);

  const { rows } = await pool.query(
    'SELECT score FROM exam_attempts WHERE student_id = $1',
    [ids.student],
  );
  assert.equal(rows[0].score, 100);
});

test('only teachers can manage their live streams', async () => {
  const created = await request(app)
    .post('/v1/live-streams')
    .set('Authorization', 'Bearer teacher')
    .send({
      title: 'Math review',
      youtubeUrl: 'https://youtu.be/example',
      isLive: true,
    })
    .expect(201);
  assert.equal(created.body.teacherId, ids.teacher);
  assert.equal(created.body.isLive, true);

  await request(app)
    .post('/v1/live-streams')
    .set('Authorization', 'Bearer student')
    .send({
      title: 'Unauthorized',
      youtubeUrl: 'https://youtu.be/example',
      isLive: true,
    })
    .expect(403);

  const visible = await request(app)
    .get('/v1/live-streams')
    .set('Authorization', 'Bearer student')
    .expect(200);
  assert.deepEqual(visible.body.map((stream) => stream.id), [created.body.id]);
});

test('notification reads and updates are limited to the signed-in user', async () => {
  const { rows } = await pool.query(
    `INSERT INTO notifications (recipient_id, title, body)
     VALUES ($1, 'Course update', 'A lesson was added.')
     RETURNING id`,
    [ids.student],
  );
  const notificationId = rows[0].id;

  const visible = await request(app)
    .get('/v1/me/notifications')
    .set('Authorization', 'Bearer student')
    .expect(200);
  assert.equal(visible.body.length, 1);
  assert.equal(visible.body[0].read, false);

  await request(app)
    .patch(`/v1/me/notifications/${notificationId}`)
    .set('Authorization', 'Bearer teacher')
    .send({ read: true })
    .expect(404);
  await request(app)
    .patch(`/v1/me/notifications/${notificationId}`)
    .set('Authorization', 'Bearer student')
    .send({ read: true })
    .expect(204);

  const updated = await request(app)
    .get('/v1/me/notifications')
    .set('Authorization', 'Bearer student')
    .expect(200);
  assert.equal(updated.body[0].read, true);
});
