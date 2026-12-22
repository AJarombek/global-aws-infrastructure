/**
 * AWS Lambda layer to upload a picture to an AWS S3 bucket.
 * @author Andrew Jarombek
 * @since 1/29/2021
 */

// The Node.js runtime on AWS Lambda includes the AWS SDK.
const { PutObjectCommand, S3Client } = require('@aws-sdk/client-s3');

const s3 = new S3Client({ region: 'us-east-1' });

exports.upload = async (bucket, base64Image, key) => {
    const body = Buffer.from(base64Image.replace(/^data:image\/\w+;base64,/, ''), 'base64')
    const type = base64Image.split(';')[0].split('/')[1]

    try {
        const data = await s3.send(new PutObjectCommand({
            Bucket: bucket,
            Key: key,
            Body: body,
            ACL: 'public-read',
            ContentEncoding: 'base64',
            ContentType: `image/${type}`
        }));

        console.info(data);
        return true;
    } catch (e) {
        console.error(`Failed to upload ${key}`);
        console.error(e);
        return false;
    }
};