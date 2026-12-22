/**
 * Tests for the aws-lambda-emails module, as installed in the AWS Lambda layer.  No email is sent.
 * @author Andrew Jarombek
 * @since 12/22/2026
 */

const assert = require('node:assert/strict');
const fs = require('node:fs');
const { createRequire } = require('node:module');
const os = require('node:os');
const path = require('node:path');
const { after, afterEach, before, beforeEach, mock, test } = require('node:test');

const requireFromLayer = createRequire(path.join(__dirname, '../nodejs/package.json'));
const { SecretsManagerClient } = requireFromLayer('@aws-sdk/client-secrets-manager');
const nodemailer = requireFromLayer('nodemailer');
const send = requireFromLayer('aws-lambda-emails');

const { createTransport } = nodemailer;
const directory = fs.mkdtempSync(path.join(os.tmpdir(), 'aws-lambda-emails-'));
const workingDirectory = process.cwd();
let transportOptions;
let sent;

before(() => {
    process.chdir(directory);
    fs.writeFileSync('email.html', '<!DOCTYPE html><html><body><p class="code">{{code}}</p></body></html>');
    fs.writeFileSync('email.css', '.code { color: red; }');
    fs.writeFileSync('other.html', '<html><head><style>@media print { p { top: 0 } }</style></head><body><p>Hi</p></body></html>');
    fs.writeFileSync('other.css', 'p { color: blue; }');
    fs.writeFileSync('logo.txt', 'logo');
});

after(() => {
    process.chdir(workingDirectory);
    fs.rmSync(directory, { recursive: true });
});

beforeEach(() => {
    sent = [];
    mock.method(console, 'info', () => {});
    mock.method(SecretsManagerClient.prototype, 'send', async () => ({ SecretString: '{"password": "test"}' }));
    mock.method(nodemailer, 'createTransport', (options) => {
        transportOptions = options;
        // Nodemailer builds the whole email, then returns it instead of connecting to a server.
        const transport = createTransport({ streamTransport: true, buffer: true });
        return { sendMail: async (email) => sent.push({ ...email, ...(await transport.sendMail(email)) }) };
    });
});

afterEach(() => mock.restoreAll());

test('sends email.html with its values filled in and email.css inlined', async () => {
    const attachments = [{ filename: 'logo.txt', path: './logo.txt', cid: 'logo@example.com' }];
    await send('Subject', 'user@example.com', attachments, undefined, undefined, { code: 'CODE12' });

    const [{ envelope, html, message }] = sent;
    assert.deepEqual(envelope, { from: 'andrew@jarombek.com', to: ['user@example.com'] });
    assert.match(message.toString(), /^Subject: Subject\r$/m);
    assert.match(html, /<p class="code" style="color: red;">CODE12<\/p>/);
    assert.match(message.toString(), /^Content-ID: <logo@example\.com>\r$/m);
});

test('signs in to Gmail with the password from Secrets Manager', async () => {
    await send('Subject');

    const [command] = SecretsManagerClient.prototype.send.mock.calls[0].arguments;
    assert.deepEqual(command.input, { SecretId: 'google-account-secret' });
    assert.equal(transportOptions.host, 'smtp.gmail.com');
    assert.equal(transportOptions.secure, true);
    assert.deepEqual(transportOptions.auth, { user: 'andrew@jarombek.com', pass: 'test' });
    assert.deepEqual(sent[0].envelope.to, ['andrew@jarombek.com']);
});

test('uses other template files, and keeps the style tags in them', async () => {
    await send('Subject', 'user@example.com', [], 'other', 'other');

    assert.match(sent[0].html, /<style>@media print/);
    assert.match(sent[0].html, /<p style="color: blue;">Hi<\/p>/);
});

test('fails when the password is unavailable or the email is not accepted', async () => {
    nodemailer.createTransport.mock.mockImplementation(() => ({
        sendMail: async () => {
            throw new Error('refused');
        }
    }));
    await assert.rejects(send('Subject'), /refused/);

    SecretsManagerClient.prototype.send.mock.mockImplementation(async () => {
        throw new Error('denied');
    });
    await assert.rejects(send('Subject'), /denied/);
});
