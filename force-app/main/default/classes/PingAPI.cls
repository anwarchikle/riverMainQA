@RestResource(urlMapping='/ping')
global without sharing class PingAPI {
    @HttpGet
    global static String test() {
        return 'working';
    }
}