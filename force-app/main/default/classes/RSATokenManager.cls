/**
 * @description       : 
 * @author            : Aniket Karmakar
 * @group             : 
 * @last modified on  : 04-14-2026
 * @last modified by  : ChangeMeIn@UserSettingsUnder.SFDoc
**/
public without sharing class RSATokenManager {
    
    private static final Long FIVE_MIN_MS = 5L * 60 * 1000;


    private static final Long SEVEN_DAYS_MS = (7L * 24 * 60 * 60 * 1000) - FIVE_MIN_MS;
    private static final Long THIRTY_DAYS_MS = (30L * 24 * 60 * 60 * 1000) - FIVE_MIN_MS;

    public static String generateToken(RSA_Token_Manager__c r){

        try{
            
            /*RSA_Token_Manager__c r = [SELECT Id, Access_Token__c, Refresh_Token__c,Last_Access_Token_Generation_Time__c,Last_Refresh_Token_Generation_Time__c FROM RSA_Token_Manager__c LIMIT 1];*/

            if(r == null){
                return 'error';
            }

            Datetime nowDt = System.now();

            
            if(String.isBlank(r.Access_Token__c)){
                System.debug('Creating New Token as Field is Blank');
                return RSAAccessTokenGenerator.generateAccessAndRefreshToken('generateBothAccessAndRefreshToken',r);
            }

            
            Long accessTokenAge = nowDt.getTime() - r.Last_Access_Token_Generation_Time__c.getTime();

            
            if(accessTokenAge < SEVEN_DAYS_MS){
                System.debug('Using Existing Token');
                return r.Access_Token__c;
            }

            
            Long refreshTokenAge = nowDt.getTime() - r.Last_Refresh_Token_Generation_Time__c.getTime();

            
            if(refreshTokenAge < THIRTY_DAYS_MS){
                System.debug('Using Refresh Token to generate Access Token');
                return RSAAccessTokenGenerator.generateAccessAndRefreshToken('generateOnlyAccessToken',r);
            }

            
            System.debug('Generating Both Tokens as Refresh Token Expired');
            return RSAAccessTokenGenerator.generateAccessAndRefreshToken('generateBothAccessAndRefreshToken',r);

        }catch(Exception e){
            System.debug('Error ===> ' + e.getMessage() + ' Line: ' + e.getLineNumber());
            return e.getMessage();
        }
    }
}