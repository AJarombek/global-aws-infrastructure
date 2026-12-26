/**
 * Tests for the upload-picture layer.  No picture is uploaded.
 * @author Andrew Jarombek
 * @since 12/26/2026
 */

const assert = require('node:assert/strict');
const path = require('node:path');
const { afterEach, beforeEach, mock, test } = require('node:test');
const { PutObjectCommand, S3Client } = require('@aws-sdk/client-s3');

const { upload } = require(path.join(__dirname, '../upload-picture-layer/nodejs/picture.js'));

const png = Buffer.from('a picture');
let sent;

beforeEach(() => {
    sent = [];
    mock.method(console, 'info', () => {});
    mock.method(console, 'error', () => {});
    mock.method(S3Client.prototype, 'send', async (command) => {
        sent.push(command);
        return { ETag: '"etag"' };
    });
});

afterEach(() => mock.restoreAll());

test('uploads the picture without its data URL prefix, as a public object of its type', async () => {
    const result = await upload('bucket', `data:image/png;base64,${png.toString('base64')}`, 'groups/a.png');

    assert.equal(result, true);
    const [command] = sent;
    assert.ok(command instanceof PutObjectCommand);
    assert.deepEqual({ ...command.input, Body: command.input.Body.toString() }, {
        Bucket: 'bucket',
        Key: 'groups/a.png',
        Body: 'a picture',
        ACL: 'public-read',
        ContentEncoding: 'base64',
        ContentType: 'image/png'
    });
});

test('reads the type from the data URL', async () => {
    await upload('bucket', `data:image/jpeg;base64,${png.toString('base64')}`, 'users/b.jpg');

    assert.equal(sent[0].input.ContentType, 'image/jpeg');
    assert.equal(sent[0].input.Body.toString(), 'a picture');
});

test('returns false when the upload fails', async () => {
    S3Client.prototype.send.mock.mockImplementation(async () => {
        throw new Error('Access Denied');
    });

    assert.equal(await upload('bucket', `data:image/png;base64,${png.toString('base64')}`, 'c.png'), false);
    assert.equal(console.error.mock.callCount(), 2);
});
