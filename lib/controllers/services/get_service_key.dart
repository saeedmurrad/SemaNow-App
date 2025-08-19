import 'package:googleapis_auth/auth_io.dart';

class GetServerKey {
  Future<String> getServerKeyToken() async {
    final scopes = const [
      'https://www.googleapis.com/auth/userinfo.email',
      'https://www.googleapis.com/auth/firebase.database',
      'https://www.googleapis.com/auth/firebase.messaging',
    ];

    final client = await clientViaServiceAccount(
      ServiceAccountCredentials.fromJson({
        "type": "service_account",
        "project_id": "semanow-e4fa5",
        "private_key_id": "6851e1358e2ca8dda5559ea889182ef587fe5c52",
        "private_key":
            "-----BEGIN PRIVATE KEY-----\nMIIEvAIBADANBgkqhkiG9w0BAQEFAASCBKYwggSiAgEAAoIBAQC9coOkgBBQF450\nsydHpLpkXDVcX2pLE2M71JNEfnu7qqLKURcje8EZM3EVIgsKKnXNNNKoyt6JHSRC\nJCZB1/hNGx/SN0yQ2gTo3ps/GBOZ4pDhNO3pX0Vs6lb2UpG0t3Ov8wxM3dl2uH/p\n6u0EvUbIXmtuIThttqoE3zuJDRkRrKowT29/9dlLmzV6dYy5jHoA2dkGLTKbSCvk\n0B7i1XL5TZ1hVFiftOGERrSGOY4Y4YcywdxBlm9sXL9jCqmgNxDpRpftGElIwx0d\nW70LOkd9jizwtYTIw5K+Zs4Ob2MzqzAcrO1WXsNIWB00dUpj3l7j7RMTRw+2mpxA\nuD/X5O7VAgMBAAECggEAKw4wEf5S9sjrxOUEi9lJzU5RiE1dHHPrDSl6UMpIN7YH\nqmB0mEljcOVKkYl7pdNRk5IqQFde7R2U5H1Pvo4lbey4ti+ANLl//Sa+dL/1kHc4\nAx7i5TOUVTULD49jcwVwgvADfyK6bitvUsvkEzwrLpWa59wf9Xtat6G+Z5708Bl/\naEMrheCNHmKWVtXI5hV9UQUXdc2NOvxoNAiT5e4pCUdX+9Tq3JmBrkbqCYBjuAwq\ngkhe43VuDzyf70Q/sZXio8XEM/RspkRehnnFbOpbt5DDVTLgzqLqWINNLitDCCc4\ng4ungR0WEqxPgsMr4wz1wLtn9DibGild7QLlmt4ILwKBgQD6IzQCWEPFj8L+3Otl\n8DUGQqaR1O3uNxhf4JNe8pz46HTqzvXyrvjL2LdZqVT7q/dRz4kQwuuv3eEPhDUv\nMF0mGUmRbm5jOCfpgkRJnV2QUYazDnuVJF1fVWkygdEJbAnLxN3xul+3JBCXUy3d\nukCmO37rZlFKHGtQeuV+XDH2JwKBgQDB4y1A6dqAlWjgip0w+O1hf4tu8vEqlWah\nbUP+2DwANzhBfeid/02s8zr+Nv3D4AfN9l3W+G0+Bz+SEbBPlSWZR9SIK8qsboTK\n5uRn0wglbEA2xorJR4FZT1XwkWo1dJNqZaRA9N8eS8CqkMlcG20VfA7SLrvPVZ2U\nEwP/ApWsowKBgCMXUTKLA2bx1h8/Ct8QJcAtFYUb5A0pOYgpz0LgsljQ86YFRse2\n+DxQuNghQ0TTSSz2+nmZfsr7S5mLqJJoLIktvv5iCaZtuFuv5LiXFQssBMOV4ox3\nv4miR9HIGHVD7NPjWGeTB95/drxj9OlIOc2YRyPrBLhq6DswIoXplTC9AoGASbBZ\n5q36iZw/e/eyvoYdUkzzZXuYBSM7Gmc4zIbKZxqVmu6LlmEN2ImpBi1ITUW8MZ9N\nEwLgIg8HLjDi3ZxF6ffO4uIh6V8nwSX38S3XjsGRtj/HR7CRjKwGcaQSxbZEwM9Y\nmgd3NUB9PVZB8WvLDbtUtrVkU+yqMzj279i/ohkCgYBYSrHZTYGrkyMQylssFYex\nbdWxEDvBWvw7ZaAB9wqDD7VjZ/fB8IEpPtTZ/fFrXrt+MxcdKYQGf+Vt+BWrSakW\ntwOy7zr8mVNBDKdg2gyu/xS5RCXKzbblI2kviKXh7uvET0LHYcwrDH3TMAI2cvdI\nF1ddH+GmU6BpyoQUKzyvGg==\n-----END PRIVATE KEY-----\n",
        "client_email":
            "firebase-adminsdk-fbsvc@semanow-e4fa5.iam.gserviceaccount.com",
        "client_id": "103391800656912233243",
        "auth_uri": "https://accounts.google.com/o/oauth2/auth",
        "token_uri": "https://oauth2.googleapis.com/token",
        "auth_provider_x509_cert_url":
            "https://www.googleapis.com/oauth2/v1/certs",
        "client_x509_cert_url":
            "https://www.googleapis.com/robot/v1/metadata/x509/firebase-adminsdk-fbsvc%40semanow-e4fa5.iam.gserviceaccount.com",
        "universe_domain": "googleapis.com"
      }),
      scopes,
    );

    final accessServerKey = client.credentials.accessToken.data;
    return accessServerKey;
  }
}
