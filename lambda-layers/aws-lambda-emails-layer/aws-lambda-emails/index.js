/**
 * Module to send an email using NodeMailer and Gmail.
 * @author Andrew Jarombek
 * @since 5/23/2020
 */

const fs = require('node:fs');
const { GetSecretValueCommand, SecretsManagerClient } = require('@aws-sdk/client-secrets-manager');
const cssInline = require('@css-inline/css-inline-wasm');
const nodemailer = require('nodemailer');

const secretsManager = new SecretsManagerClient({ region: 'us-east-1' });

const cssInlineReady = cssInline.initWasm({
    module_or_path: fs.readFileSync(require.resolve('@css-inline/css-inline-wasm/index_bg.wasm'))
});

/**
 * Main function to configure and send an email.
 * @param subject The subject line of the email.
 * @param to Who the email is sent to.
 * @param attachments Email attachment files.
 * @param htmlFilename Name of the html file to use for the email body.
 * @param cssFilename Name of the css file used to style the email body.
 * @param replacementValues Values in the HTML file to replace.  The name of the properties in the
 * object matches values in the html to replace.  These properties values are the
 * replacement values.
 * @return {Promise<void>} Resolves once Gmail accepts the email.  Functions must await it, since AWS Lambda
 * stops a function when its handler finishes.
 */
async function send(subject, to="andrew@jarombek.com", attachments = [], htmlFilename="email",
                    cssFilename="email", replacementValues = {}) {

    // Read the contents of the HTML and CSS files to send with the email
    let html = fs.readFileSync(`./${htmlFilename}.html`, 'utf8');
    const css = fs.readFileSync(`./${cssFilename}.css`, 'utf8');

    // Replace the templates in the HTML
    for (const key in replacementValues) {
        html = replace(html, key, replacementValues[key]);
    }

    const styledHtml = await inlineCss(html, css);

    const { SecretString } = await secretsManager.send(
        new GetSecretValueCommand({ SecretId: 'google-account-secret' })
    );
    const { password } = JSON.parse(SecretString);

    await sendMail(createTransport(password), subject, to, attachments, styledHtml);
    console.info(`Sent email: ${subject}`);
}

/**
 * Inline CSS styles in an HTML document, since most email clients ignore stylesheets.
 * @param html HTML document to style.  Its own style and link tags are left alone.
 * @param css Styles to inline.
 * @return {Promise<string>} The styled HTML document.
 */
async function inlineCss(html, css) {
    await cssInlineReady;
    return cssInline.inline(html, {
        extraCss: css,
        inlineStyleTags: false,
        keepStyleTags: true,
        keepLinkTags: true,
        loadRemoteStylesheets: false
    });
}

/**
 * Configure how the email is transported.
 * @param password Application specific Gmail password used to send emails in a secure manner.
 */
function createTransport(password) {
    return nodemailer.createTransport({
        host: 'smtp.gmail.com',
        port: 465,
        secure: true,
        auth: {
            user: 'andrew@jarombek.com',
            pass: password
        }
    });
}

/**
 * Helper method to send the email.
 * @param transport Transport object used to send emails.
 * @param subject The subject line of the email.
 * @param to Who the email is sent to.
 * @param attachments Email attachment files.
 * @param html Styled HTML file used as the email body.
 * @return {Promise<object>} Resolves once the email is accepted.
 */
function sendMail(transport, subject, to, attachments, html) {
    return transport.sendMail({
        from: 'Andrew Jarombek<andrew@jarombek.com>',
        to,
        subject,
        html,
        attachments
    });
}

/**
 * Replace a template item in a string.  Templates are denoted by the {{<template>}} pattern
 * @param string -The string with the template items
 * @param substring The <template> identifier
 * @param replacement String that will replace the template item
 * @return {Object|string|void|*} A new string - note strings are immutable so a new string
 * object will be made.
 */
function replace(string, substring, replacement) {
    return string.replace(`{{${substring}}}`, replacement);
}

module.exports = send;
