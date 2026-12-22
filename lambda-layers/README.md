### Overview

This directory contains infrastructure for AWS Lambda layers that are reused throughout my applications.

### Files

| Filename                  | Description                                                                       |
|---------------------------|-----------------------------------------------------------------------------------|
| `aws-lambda-emails-layer` | JavaScript source code and tests for the `aws-lambda-emails-layer` layer.         |
| `upload-picture-layer`    | JavaScript source code for the `upload-picture-layer` AWS Lambda layer.           |
| `main.tf`                 | The main Terraform module containing infrastructure for AWS Lambda layers.        |

### Commands

**Test the emails layer**

```bash
nvm use v24
cd aws-lambda-emails-layer/nodejs
npm ci --install-links
npm test
```

`npm ci --install-links` copies the `aws-lambda-emails` module, so run it again after changing the module.  Terraform 
builds the layer the same way, and needs Node.js 24.

### Using the Layers

Both layers are for functions on the `nodejs24.x` runtime.  Functions must await the promises they return.

```javascript
const send = require('aws-lambda-emails');
const { upload } = require('/opt/nodejs/picture');
```
