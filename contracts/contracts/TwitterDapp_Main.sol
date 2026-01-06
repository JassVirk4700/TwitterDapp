// SPDX-License-Identifier: MIT
pragma solidity ^0.8.0;

interface IProfile {
    struct UserProfile {
        string displayName;
        string bio;
    }

    function getProfile(address _user) external view returns (UserProfile memory);
}

contract Twitter {
    // --- State ---
    uint16 public MAX_TWEET_LENGTH = 280;
    IProfile public profileContract;
    address public owner;
    
    struct Tweet {
        uint256 id;
        address author;
        string content;
        uint256 timestamp;
        uint256 likes;
    }

    mapping(address => Tweet[]) private _tweets;

    event TweetCreated(uint256 indexed id, address indexed author, string content, uint256 timestamp);
    event TweetLiked(address indexed liker, address indexed tweetAuthor, uint256 indexed tweetId, uint256 newLikeCount);
    event TweetUnliked(address indexed unliker, address indexed tweetAuthor, uint256 indexed tweetId, uint256 newLikeCount);

    error InvalidProfileContract();
    error UserNotRegistered();
    error TweetDoesNotExist();
    error TweetHasNoLikes();
    error NotOwner();

    modifier onlyRegistered() {
        if (address(profileContract) == address(0)) revert InvalidProfileContract();
        IProfile.UserProfile memory p = profileContract.getProfile(msg.sender);
        if (bytes(p.displayName).length == 0) revert UserNotRegistered();
        _;
    }

    modifier onlyOwner() {
        if (msg.sender != owner) revert NotOwner();
        _;
    }

    constructor(address _profileContract) {
        owner = msg.sender;
        if (_profileContract == address(0)) revert InvalidProfileContract();
        profileContract = IProfile(_profileContract);
    }

    function changeTweetLength(uint16 newTweetLength) external onlyOwner {
        MAX_TWEET_LENGTH = newTweetLength;
    }

    function setProfileContract(address _profileContract) external onlyOwner {
        if (_profileContract == address(0)) revert InvalidProfileContract();
        profileContract = IProfile(_profileContract);
    }

    function createTweet(string calldata _tweet) external onlyRegistered {
        require(bytes(_tweet).length <= MAX_TWEET_LENGTH, "TWEET_TOO_LONG");

        Tweet memory newTweet = Tweet({
            id: _tweets[msg.sender].length,
            author: msg.sender,
            content: _tweet,
            timestamp: block.timestamp,
            likes: 0
        });

        _tweets[msg.sender].push(newTweet);

        emit TweetCreated(newTweet.id, newTweet.author, newTweet.content, newTweet.timestamp);
    }

    function getTweet(address author, uint256 index) public view returns (Tweet memory) {
        if (index >= _tweets[author].length) revert TweetDoesNotExist();
        return _tweets[author][index];
    }

    function getMyTweet(uint256 index) external view returns (Tweet memory) {
        return getTweet(msg.sender, index);
    }

    function getAllTweets(address author) external view returns (Tweet[] memory) {
        return _tweets[author];
    }

    function likeTweet(address author, uint256 id) external onlyRegistered {
        if (id >= _tweets[author].length) revert TweetDoesNotExist();
        _tweets[author][id].likes++;
        emit TweetLiked(msg.sender, author, id, _tweets[author][id].likes);
    }

    function unlikeTweet(address author, uint256 id) external onlyRegistered {
        if (id >= _tweets[author].length) revert TweetDoesNotExist();
        if (_tweets[author][id].likes == 0) revert TweetHasNoLikes();
        _tweets[author][id].likes--;
        emit TweetUnliked(msg.sender, author, id, _tweets[author][id].likes);
    }

    function getTotalLikes(address author) external view returns (uint256) {
        uint256 total;
        Tweet[] storage list = _tweets[author];
        for (uint256 i = 0; i < list.length; i++) {
            total += list[i].likes;
        }
        return total;
    }
}
