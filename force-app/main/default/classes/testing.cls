@RestResource(urlMapping='/testings')
global class testing {
	@HttpPost
    global static string updateMessageStatus(){
        return 'testing';
    }
}